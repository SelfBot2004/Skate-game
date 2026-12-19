import unittest

from j17_preflight import get
from footway_clearance_inventory import inventory, overlap, physical

class FootwayClearances(unittest.TestCase):
    def test_width_uses_authored_full_width(self):
        row={"kind":"line","points":[[0,0],[10,0]],"width":2.0}
        a=physical(row)
        b=physical({**row,"points":[[0,1.5],[10,1.5]]})
        self.assertAlmostEqual(a.GetEnvelope()[3]-a.GetEnvelope()[2],2.0,places=5)
        self.assertGreater(overlap(a,b),4.99)
        c=physical({**row,"points":[[0,2.05],[10,2.05]]})
        self.assertEqual(overlap(a,c),0.0)

    def test_shared_plan_and_different_holds_remain_visible(self):
        data=inventory(get("Breakwater_Docks_Masterplan_R7_1.json"),
                       get("R7_2_Traffic_and_Detail_Register.json"))
        self.assertEqual(data["path_count"],62)
        self.assertEqual(data["hold_count"],77)
        paths={r["id"]:r for r in data["paths"]}
        self.assertEqual(len(paths),62)
        self.assertTrue(all(r["survey_m"]>0 for r in paths.values()))
        w3=paths["W3-02"]
        self.assertIn("K3-02",{x["id"] for x in w3["intersections"] if x["kind"]=="skate_routes"})
        self.assertIn("ACC-B15",{x["id"] for x in w3["intersections"] if x["kind"]=="paths"})
        w6=paths["W6-B14"]
        self.assertIn("PC49",{x["id"] for x in w6["intersections"] if x["kind"]=="hold"})
        self.assertNotIn("W6-B14",{x["id"] for x in w6["intersections"]})

if __name__=="__main__":
    unittest.main()
