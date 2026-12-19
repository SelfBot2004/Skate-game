import unittest

from live_road_opportunities import current_stage


class LiveRoadIntervals(unittest.TestCase):
    BASE = {"E01": {"bound": 20, "all_prior": [(5, 10)]}}

    def test_new_native_mileage_becomes_staged_too(self):
        latest = {"remaining_by_road": [
            {"road": "E01", "unbuilt_intervals_s_m": [[0, 5], [14, 20]]}
        ]}
        self.assertEqual(current_stage(self.BASE, latest), {"E01": [{"s_m": [5, 14]}]})

    def test_missing_old_coverage_is_not_silently_rescreened(self):
        stale = {"remaining_by_road": [
            {"road": "E01", "unbuilt_intervals_s_m": [[0, 6], [10, 20]]}
        ]}
        with self.assertRaisesRegex(ValueError, "lost previously staged road"):
            current_stage(self.BASE, stale)

    def test_different_survey_cannot_replace_own(self):
        with self.assertRaisesRegex(ValueError, "road IDs differ"):
            current_stage(self.BASE, {"remaining_by_road": []})
