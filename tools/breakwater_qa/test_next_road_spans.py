"""Regression tests for the sampled route-local reservation screen."""

import unittest

from next_road_spans import (
    CAP, CLEAR, get, geometry, line, point, registered_buffers,
)


class RegisteredBufferTests(unittest.TestCase):
    def test_only_roads_named_by_register_get_extended_reserve(self):
        traffic = {
            "physical_crossing_candidates": [
                {"id": "PC-example", "road": "A", "ends": [
                    [[0, -2], [0, 2]], [[10, -2], [10, 2]],
                ]},
            ],
            "junctions": [
                {"id": "J-example", "roads": ["A", "B"], "point_xz": [15, 0]},
            ],
        }
        buffers = registered_buffers(traffic)
        self.assertEqual(set(buffers), {"A", "B"})
        self.assertEqual(set(buffers["A"]), {"PC-example:1", "PC-example:2", "J-example"})
        self.assertEqual(set(buffers["B"]), {"J-example"})
        crossing = buffers["A"]["PC-example:1"]
        self.assertAlmostEqual(crossing.Distance(point([6.5, 1.9])), .5)
        self.assertTrue(crossing.Contains(point([0, 7.9])))
        self.assertAlmostEqual(buffers["B"]["J-example"].Distance(point([23.5, 0])), .5)

    def test_real_j10_regression(self):
        traffic = get("R7_2_Traffic_and_Detail_Register.json")
        terrain = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
        profile = next(r["stations_m_x_z_y"] for r in terrain["road_profiles"] if r["id"] == "R401")
        end = lambda s: geometry(profile, 412.5-CAP, s+CAP, 6.26, 6.26, .1)
        buffers = registered_buffers(traffic)["R401"]
        self.assertLess(end(453.5).Distance(buffers["J10"]), CLEAR)
        self.assertGreater(end(452.75).Distance(buffers["J10"]), CLEAR)
        pc39 = next(r for r in traffic["physical_crossing_candidates"] if r["id"] == "PC39")
        self.assertTrue(buffers["PC39:1"].Equals(line(pc39["ends"][0]).Buffer(6., 24)))

    def test_n01_approach_vs_old_shortlist_and_e06(self):
        traffic = get("R7_2_Traffic_and_Detail_Register.json")
        terrain = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
        profiles = {r["id"]: r["stations_m_x_z_y"] for r in terrain["road_profiles"]}
        overlay = get("R7_4_Integration_and_Stunt_Register.json")
        profiles.update({r["id"]: r["stations_m_x_z_y"] for r in overlay["terrain_profile_overrides"]})
        buffers = registered_buffers(traffic)
        for road, junction, original, corrected, end, half in (
            ("N01", "J02", 80., 80.5, 102.25, 6.26),
            ("E06", "J20", 6.25, 9.75, 36.5, 5.36),
        ):
            with self.subTest(road=road):
                before = geometry(profiles[road], original-CAP, end+CAP, half, half, .1)
                after = geometry(profiles[road], corrected-CAP, end+CAP, half, half, .1)
                self.assertLess(before.Distance(buffers[road][junction]), CLEAR)
                self.assertGreater(after.Distance(buffers[road][junction]), CLEAR)


if __name__ == "__main__":
    unittest.main()
