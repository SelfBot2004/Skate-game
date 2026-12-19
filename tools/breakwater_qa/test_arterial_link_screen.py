"""Regression checks for the four arterial links and no-pair controls."""
import unittest

from arterial_link_screen import analyze


class ArterialLinkScreenTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.base=analyze(.10)["roads"]
        cls.fine=analyze(.05)["roads"]

    def test_measured_links_all_blocked(self):
        r=self.base
        self.assertEqual([x["gap_s_m"] for x in r["R401"]["links"]],
                         [[203.25,220.25],[231.75,271.25],[318.75,412.5]])
        self.assertEqual([x["gap_s_m"] for x in r["E05"]["links"]],[[27.75,122]])
        self.assertEqual([len(x["chainage_holds_in_trial"]) for x in r["R401"]["links"]],[1,1,2])
        self.assertEqual(len(r["E05"]["links"][0]["chainage_holds_in_trial"]),4)
        for name in ("R401","E05"):
            for link in r[name]["links"]:
                self.assertFalse(link["qualifies_for_native_trial"])
                self.assertFalse(link["plan_clear_layouts"])

    def test_asphalt_only_still_blocks(self):
        keys=dict(R401=[("PC41:1","K5-03"),("J23","R403"),("J24","J25","PC46:1")],
                  E05=[("J21","PC04:1","PC18:1","PC34:1","PC50:1")])
        for route, blockade in keys.items():
            for link, names in zip(self.base[route]["links"],blockade):
                collisions=link["layouts"]["asphalt_only"]["protected_conflicts"]
                for name in names:
                    self.assertGreater(collisions[name]["overlap_m2"],20.)
        far=self.base["R401"]["links"][-1]["layouts"]
        self.assertTrue(far["asphalt_only"]["whole_ribbon_is_valid"])
        for extra in ("dual_walk","left_walk","right_walk"):
            self.assertFalse(far[extra]["whole_ribbon_is_valid"])

    def test_no_fabricated_pair(self):
        for road in ("E06","N05"):
            self.assertTrue(self.base[road]["no_existing_pair"])
            self.assertEqual(self.base[road]["links"],[])

    def test_finer_grid_does_not_change_decision(self):
        for r,road in self.base.items():
            for a,b in zip(road["links"],self.fine[r]["links"]):
                self.assertEqual(a["qualifies_for_native_trial"],b["qualifies_for_native_trial"])
                for k,x in a["layouts"].items():
                    y=b["layouts"][k]
                    self.assertEqual(x["whole_ribbon_is_valid"],y["whole_ribbon_is_valid"])
                    self.assertEqual(x["protected_conflicts"].keys(),y["protected_conflicts"].keys())
                    for name,c in x["protected_conflicts"].items():
                        self.assertLess(abs(c["overlap_m2"]-y["protected_conflicts"][name]["overlap_m2"]),.001)


if __name__=="__main__":
    unittest.main()
