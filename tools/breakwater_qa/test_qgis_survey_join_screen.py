import unittest

from qgis_survey_join_screen import read, screen


class SurveyJoinScreenTest(unittest.TestCase):
    def test_current_survey_locations_match_their_registered_axes(self):
        data = screen(read("Breakwater_Docks_Masterplan_R7_1.json"),
                      read("R7_2_Traffic_and_Detail_Register.json"))
        sites = data["sites"]
        self.assertEqual(sum(s["kind"] == "junction" for s in sites), 25)
        self.assertEqual(sum(s["kind"] == "crossing" for s in sites), 52)
        self.assertEqual(len({s["id"] for s in sites}), 77)
        self.assertEqual(sum(len(s["legs"]) for s in sites), 166)
        self.assertTrue(all("centreline_offset_m" in leg for s in sites for leg in s["legs"]))
        mouth = next(s for s in sites if s["id"] == "J01")
        off = {leg["id"]: leg["centreline_offset_m"] for leg in mouth["legs"]}
        self.assertAlmostEqual(off["R401"], 3.94574, places=5)
        self.assertLess(off["N01"], .001)

    def test_reports_unknown_axes_without_fabricating_a_connection(self):
        out = screen({"items": [{"id":"Road", "kind":"line", "layer":"roads", "points":[[0,0],[10,0]]}]},
                     {"junctions": [{"id":"J", "roads":["Road","Missing"], "point_xz":[5,2]}],
                      "physical_crossing_candidates":[]})
        legs = out["sites"][0]["legs"]
        self.assertNotIn("centreline_offset_m", legs[0])
        self.assertEqual(legs[1]["projected_xz_m"], [5,0])
        self.assertEqual(legs[1]["centreline_offset_m"], 2)


if __name__ == "__main__":
    unittest.main()
