"""Plan regression for shared and independent held sites (requires OGR)."""
import unittest

from junction_crossing_dependencies import analyze, components, project


class JunctionDependencyTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.report = analyze()
        cls.fine = analyze(.05)

    def test_complete_hold_ledger(self):
        r = self.report
        self.assertEqual((r["junctions"],r["crossing_sites"],r["crossing_source_records"]),(25,52,58))
        self.assertEqual(len(r["held_records"]),77)
        self.assertTrue(all(q["status"]=="HELD_PLAN_ONLY" for q in r["held_records"].values()))

    def test_dependencies_require_common_road(self):
        r = self.report
        self.assertEqual(sum(r["contact_counts"].values()),39)
        self.assertEqual(len(r["same_road_joint_design_groups"]),19)
        self.assertIn(("J06","J15","PC15"),r["same_road_joint_design_groups"])
        self.assertTrue(any(x["a"]=="PC12" and x["b"]=="PC13" and not x["common_roads"]
                            for x in r["additional_spatial_coordination_links"]))
        self.assertIn("J19",r["isolated_among_all_held_sites"])

    def test_higher_resolution_keeps_approach_decisions(self):
        r,f = self.report,self.fine
        for k in ("same_road_joint_design_groups","additional_spatial_coordination_links"):
            self.assertEqual(r[k],f[k])
        for key,q in r["held_records"].items():
            for road,p in q["approaches"].items():
                other = f["held_records"][key]["approaches"][road]
                self.assertLess(abs(p["lateral_offset_m"]-other["lateral_offset_m"]),.002)
                self.assertEqual(p["authored_hold_including_point"],other["authored_hold_including_point"])
        j19 = r["held_records"]["J19"]
        self.assertEqual(j19["positive_site_overlap_count"],0)
        self.assertAlmostEqual(j19["approaches"]["E03"]["metres_from_lower_staging"],1.843)
        self.assertEqual(r["held_records"]["J10"]["site_overlaps"][0]["id"],"K3-21")

    def test_synthetic_geometry_and_dependency_graph(self):
        self.assertEqual(components(["J1","J2","PC1","PC2"],[("J1","PC1"),("J2","PC1")]),
                         [("J1","J2","PC1"),("PC2",)])
        self.assertEqual(project([(10.,(0.,0.)),(20.,(4.,0.))],(2.,3.)),(3.,15.))


if __name__=="__main__":
    unittest.main()
