"""Regression controls for the exhaustive held-road-gap inventory."""
import unittest
from road_link_inventory import build, get


class RoadLinkInventory(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.coarse = build()
        cls.fine = build(.05)

    def test_no_missing_small_interspan_gaps(self):
        ledger = get("R74_Road_Staging_Public_Handoff.json")
        expected = {(road, a[1], b[0]) for road, pieces in ledger.items()
                    for spans in [sorted(x["s_m"] for x in pieces)]
                    for a,b in zip(spans, spans[1:])}
        got = {(g["road"], *g["gap_m"]) for g in self.coarse["gaps"]}
        self.assertEqual(got, expected)
        self.assertEqual(len(got), len(self.coarse["gaps"]))
        self.assertIn(("N01", 102.25, 107.5), got)
        self.assertIn(("N08", 42.25, 47.5), got)
        self.assertEqual(len(got), 24)

    def test_mesh_spacing_does_not_change_dispositions(self):
        self.assertEqual(
            [(r["id"], r["reading"]) for r in self.coarse["gaps"]],
            [(r["id"], r["reading"]) for r in self.fine["gaps"]],
        )

    def test_holds_are_not_cleared_by_nominal_footprint(self):
        held = self.coarse
        self.assertEqual(held["junctions_held_separate"], 25)
        self.assertEqual(held["crossings_held_separate"], 52)
        e03 = [g for g in held["gaps"] if g["road"] == "E03"]
        self.assertEqual(len(e03), 3)
        for gap in e03:
            self.assertEqual(gap["reading"], "blocked_by_registered_section_hold")
            for layout in ("asphalt_kerbs_only", "both_1p8m_footways"):
                self.assertFalse(gap["screen"]["rebuild_both_with_feathers"][layout]["passes_plan_screen"])


if __name__ == "__main__":
    unittest.main()
