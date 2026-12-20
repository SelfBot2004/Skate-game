import json
from pathlib import Path
import unittest

from j08_source_face_witness import run


class WitnessTest(unittest.TestCase):
    def test_recorded_native_and_ogr_agree(self):
        qa = Path(__file__).parent
        native = json.loads((qa / "j08-source-face-witness-native.json").read_text())
        report = json.loads((qa / "j08-source-face-witness-ogr.json").read_text())
        self.assertEqual(run(native), report)
        center = [r for r in report["witnesses"] if r["station"] == 393 and r["u"] == 0]
        self.assertEqual([r["exact_shared_support_faces"] for r in center], [1, 6, 1])
        self.assertEqual([r["same_normal"] for r in center], [True, False, True])
        self.assertEqual(len(native["errors"]), 14)

if __name__ == "__main__":
    unittest.main()
