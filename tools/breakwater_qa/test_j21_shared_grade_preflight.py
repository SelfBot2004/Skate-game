"""Reproducibility conditions for the J21 held crossing screen."""
import unittest

from j21_shared_grade_preflight import run


class J21PreflightTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.report = run()

    def test_both_radial_arm_fits_require_one_owner(self):
        overlaps = self.report["independent_formation_area_overlaps_m2"]
        self.assertGreater(overlaps["raw_J21_E05_E06_overlap"], 49.)
        self.assertGreater(overlaps["returned_J21_E05_E06_overlap"], 49.)
        self.assertEqual(self.report["C2_E06_return"]["P72_area_overlap_m2"], 0.)

    def test_walk_requires_real_shared_formation_at_corner(self):
        crossing = self.report["PC34"]
        self.assertGreater(crossing["longitudinal_W3_10_overlap_outside_PC34_buffer_m2"], 6.5)
        self.assertEqual(crossing["asphalt_W3_10_overlap_outside_PC34_buffer_m2"], 0.)
        self.assertLess(abs(self.report["J21"]["crown_datum_delta_mm"]), 2.)
        self.assertIn("PLAN_ONLY", self.report["status"])


if __name__ == "__main__":
    unittest.main()
