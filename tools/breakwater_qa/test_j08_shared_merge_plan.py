"""Geometry regressions for the held, unbuilt J08 design study."""
import unittest

from j08_shared_merge_plan import audit


class J08PlanTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.result, cls.scene = audit()

    def test_surveyed_ribbons_are_not_safe_independent_owners(self):
        baseline = self.result["baseline"]
        self.assertGreater(baseline["raw_compact_formation_overlap_m2"]["N03xN12"], 90.)
        self.assertIn("L-N03-14", baseline["independent_asphalt"]["conflicts"])
        self.assertIn("L-N04-06", baseline["independent_dual_formation"]["conflicts"])

    def test_early_merge_clears_fixed_lamps_and_protects_clear_walks(self):
        option = self.result["keep_lamp_early_merge"]
        self.assertEqual(option["asphalt_owner_polygon_count"], 1)
        self.assertEqual(option["carriageway"]["conflicts"], [])
        self.assertGreater(option["carriageway"]["minimum_m"]["L-N03-14"], 1.8)
        path = option["footways"]
        self.assertFalse(path["n04_east_direct_blocked"]["footway_passes_plan"])
        self.assertEqual(path["n04_east_direct_blocked"]["conflicts"], ["L-N04-06"])
        for id in ("n03_north_through", "n12_south_to_n04_west", "n04_east_lamp_bypass"):
            self.assertTrue(path[id]["footway_passes_plan"])
            self.assertEqual(path[id]["asphalt_overlap_area_m2"], 0.)

    def test_shared_plane_has_no_sampled_terminal_level_step(self):
        self.assertLess(self.result["grade_at_junction"]["N03"]["y_m"] -
                        self.result["grade_at_junction"]["N04"]["y_m"], .001)
        for row in self.result["shared_grade"]["sampled_n04_strips"].values():
            self.assertEqual(row["terminal_shared_grade_error_mm"], 0.)
            self.assertEqual(row["unchanged_s173_tie_error_mm"], 0.)
            self.assertLess(row["max_longitudinal_grade_pct"], 2.5)

    def test_never_credits_held_mileage_or_claims_a_cut(self):
        self.assertEqual(self.result["unique_credit_m"], 0)
        self.assertEqual(self.result["status"], "PLANNING_ONLY_J08_REMAINS_CLOSED")
        self.assertEqual(self.result["registered_holds"]["N03"], [(399.939, 423.939)])
        self.assertGreater(self.result["unaltered_vehicle_gate_reserves"], 0)
        self.assertIn("NOT DESIGNED", self.result["keep_lamp_early_merge"]["terrain_cut_status"])
        self.assertEqual(self.scene["type"], "FeatureCollection")


if __name__=="__main__":
    unittest.main()
