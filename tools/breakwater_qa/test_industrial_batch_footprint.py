"""Guard against counting old formed pavement or opening a protected plaza."""
from copy import deepcopy
import json
import unittest
from industrial_batch_footprint import analyze, MANIFEST


class IndustrialBatchTest(unittest.TestCase):
    def setUp(self):
        self.spans = json.loads(MANIFEST.read_text())["spans"]

    def test_six_clear_industrial_reaches(self):
        report = analyze(self.spans)
        self.assertEqual(report["new_one_owner_proposal_m"], {"R401":72.0,"R402":13.5})
        self.assertEqual(report["old_staged_spans"],4)
        self.assertEqual(report["pass4_guards"],32)
        self.assertEqual(report["j22_preflight"]["status"],"HELD_NO_SHARED_PAVEMENT_OR_LEVEL_BLEND")

    def test_prior_taper_not_station_arithmetic(self):
        draft = deepcopy(self.spans)
        next(row for row in draft if row["id"]=="R401J24North")["end_m"]=408.75
        with self.assertRaisesRegex(ValueError,r'R401J24North.*staged:R401:4'):
            analyze(draft)

    def test_chainage_hold_is_not_new_pavement(self):
        draft = deepcopy(self.spans)
        next(row for row in draft if row["id"]=="R401J22Approach")["end_m"]=101.0
        with self.assertRaisesRegex(ValueError,"enters marking hold"):
            analyze(draft)


if __name__=="__main__":
    unittest.main()
