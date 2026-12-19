"""Repeat the splice checks at a finer spacing without changing the gate."""
import json
import unittest

from n08_gap_screen import TARGET, analyze


class GapScreen(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.saved=json.loads(TARGET.read_text())
        cls.dense=analyze(.0125)

    def test_existing_portal_splice_rejected_even_without_feather(self):
        for report in (self.saved,self.dense):
            self.assertEqual(report["hard_gap_s"],[42.25,47.5])
            self.assertEqual(report["full_width_cases"]["as_surveyed"]["below_clearance"],["L-N08-02"])
            self.assertGreater(report["hard_surface_only_without_feather_diagnostic"]["lamp_overlap_m2"],0.)
            short=report["full_width_cases"]["offset_between_fixed_portals"]
            self.assertIn("invalid_footprint",short)
            self.assertFalse(short["fits_plan_alignment_screen"])

    def test_road_reprofile_changes_fixed_drain_relationship(self):
        for report in (self.saved,self.dense):
            cases=report["full_width_cases"]
            self.assertTrue(cases["long_road_reprofile"]["fits_plan_alignment_screen"])
            self.assertGreater(cases["long_road_reprofile"]["drain_to_east_asphalt_edge_m"],
                               cases["as_surveyed"]["drain_to_east_asphalt_edge_m"]+.65)

    def test_east_walk_detour_screen(self):
        for report in (self.saved,self.dense):
            variants=report["east_walk_detours"]
            self.assertFalse(variants["3.55"]["fits_plan_alignment_screen"])
            self.assertTrue(variants["4.15"]["fits_plan_alignment_screen"])
            self.assertGreaterEqual(variants["4.15"]["nearest_m"]["L-N08-02"],.50)
            self.assertEqual(variants["4.15"]["drain_to_east_asphalt_edge_m"],
                             report["full_width_cases"]["as_surveyed"]["drain_to_east_asphalt_edge_m"])
        self.assertAlmostEqual(self.saved["east_walk_detours"]["4.15"]["min_local_radius_m"],
                               self.dense["east_walk_detours"]["4.15"]["min_local_radius_m"],places=2)


if __name__=="__main__":
    unittest.main()
