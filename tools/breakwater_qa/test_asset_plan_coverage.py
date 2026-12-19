import copy
import json
from pathlib import Path
import tempfile
import unittest

from asset_plan_coverage import NOTES, REGISTER, compile_coverage


class CoverageTest(unittest.TestCase):
    def test_complete_and_unknown_was_not_relabelled_missing(self):
        root=Path(".")
        output=compile_coverage(root,json.loads((root/REGISTER).read_text()),json.loads((root/NOTES).read_text()))
        self.assertEqual(output["planned_count"],315)
        self.assertEqual(sum(output["coverage_counts"].values()),315)
        self.assertIn("not_yet_mapped",output["coverage_counts"])

    def test_unknown_duplicate_and_outside_evidence(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/"proof.json").write_text("{}")
            register=dict(asset_type_count=1,assets=[dict(id="A001",family="Building architecture",asset_type="wall")])
            row=dict(id="A001",anchor="B1",state="native_preview",repository_evidence=["proof.json"],note="Grounded wall")
            for key,value in [("id","unknown"),("repository_evidence",["../proof.json"]),("state","live")]:
                bad=copy.deepcopy(row)
                bad[key]=value
                with self.assertRaises(ValueError):
                    compile_coverage(root,register,dict(entries=[bad]))
            with self.assertRaises(ValueError):
                compile_coverage(root,register,dict(entries=[row,row]))


if __name__=="__main__":
    unittest.main()
