import json
import tempfile
import unittest
from pathlib import Path
from production_preflight import report

class PreflightTests(unittest.TestCase):
    def test_missing_ledgers(self):
        with tempfile.TemporaryDirectory() as tmp:
            result = report(Path(tmp))
            self.assertEqual(len(result["missing_ledgers"]), 3)
            self.assertIsNone(result["roads"]["coverage_percent"])

    def test_coverage(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            qa = root / "docs/breakwater-docks/qa"
            qa.mkdir(parents=True)
            (qa/"road-link-pass-progress.json").write_text(json.dumps({
                "tested_closed_preview_total_m": 60, "still_unbuilt_m": 40}))
            result = report(root)
            self.assertEqual(result["roads"]["coverage_percent"], 60)
            self.assertEqual(len(result["missing_ledgers"]), 2)

if __name__ == "__main__":
    unittest.main()
