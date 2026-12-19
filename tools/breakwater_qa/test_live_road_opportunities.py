import unittest

from pathlib import Path

from live_road_opportunities import current_stage, shared_preview_exclusions
from next_road_spans import intervals_complement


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


    def test_paved_but_uncredited_shared_approaches_are_not_independent_queue(self):
        qa = Path(__file__).resolve().parents[2] / "docs" / "breakwater-docks" / "qa"
        excluded = shared_preview_exclusions(qa)
        r401 = excluded["R401"]
        self.assertEqual(r401, [[100.25, 122.0], [322.143304, 366.25]])
        self.assertEqual(list(intervals_complement((318.75,360), r401)), [(318.75, 322.143304)])
        self.assertEqual(list(intervals_complement((98.75,123.75), r401)), [(98.75,100.25),(122.0,123.75)])
        self.assertEqual(excluded["E06"], [[47.0,53.0]])
