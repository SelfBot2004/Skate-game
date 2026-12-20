"""Focused synthetic controls for the N04 relocated native-rim screen."""
import unittest

from n04_va_y04_s81_relocated_rim import build, FEATHER, MACRO


def square(a, b, c, d, grade):
    def point(x, z):
        return [x, grade * (x + 81), z]
    return [[point(a, c), point(b, c), point(a, d)],
            [point(b, c), point(b, d), point(a, d)]]


class RimRelocation(unittest.TestCase):
    def test_whole_steep_face_enclosed_without_hard_cut(self):
        export = dict(scope="ACTUAL_UNCHANGED_HELD_DISTRICT_READ_ONLY", failures=[],
                      locked_gate_native_hits=10, original_held_panel_native_hits=12,
                      native_triangles={
                          FEATHER: square(-80.18, -80.08, 221.65, 221.87, .07),
                          MACRO: square(-81, -79, 220, 223, 0),
                          "ControlHard": square(-80.02, -79.90, 221.6, 222, 0)})
        trials = build(export)["trials"]
        for trial in trials:
            self.assertTrue(trial["eligible_for_native_probing"])
            self.assertEqual(trial["included_steep_face_indices"], [(FEATHER, 0), (FEATHER, 1)])
            self.assertGreaterEqual(trial["steep_face_clearance_m"], trial["margin_m"] - .0002)
        export["native_triangles"]["ControlHard"] = square(-80.09, -80.07, 221.65, 221.87, 0)
        for trial in build(export)["trials"]:
            self.assertGreater(trial["hard_overlap_m2"], 0)
            self.assertFalse(trial["eligible_for_native_probing"])


if __name__ == "__main__":
    unittest.main()
