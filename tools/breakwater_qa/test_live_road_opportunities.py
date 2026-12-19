import unittest

from pathlib import Path

from live_road_opportunities import current_stage, shared_preview_exclusions, vehicle_access_reserves
from next_road_spans import geometry, get, intervals_complement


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


    def test_vehicle_gate_covers_both_n04_gap_formations(self):
        overlay = get("R7_4_Integration_and_Stunt_Register.json")
        access = get("R7_3_Whole_Map_Corrections.json")
        reserves = vehicle_access_reserves(overlay, access)
        self.assertTrue({"VA-Y01", "VA-Y02", "VA-Y04", "VA-Y06"} <= reserves.keys())
        row = next(row for row in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]
                   if row["id"] == "N04")
        for lo,hi in ((65,67.75),(73.25,76)):
            formation=geometry(row["stations_m_x_z_y"],lo,hi,3.91,6.11,0.1)
            self.assertIsNotNone(formation)
            self.assertGreater(formation.Intersection(reserves["VA-Y04"]).GetArea(),0.1)
