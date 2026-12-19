import unittest
from decimal import Decimal
from pathlib import Path

from road_additive_batch import BASE, measure, mk_index, runtime_claims, runtime_formation_audit, sub

class RoadAdditiveBatchTest(unittest.TestCase):
    def test_exact_old_total_and_prior_links(self):
        roads=mk_index()
        public=sum(measure(b["stages"]) for b in roads.values())
        prior=sum(measure(b["previously_built"]) for b in roads.values())
        self.assertEqual(public,Decimal("1174.65"))
        self.assertEqual(prior-public,Decimal("40.50"))
        self.assertEqual(set(BASE),{"N01","E02","N08"})

    def test_trial_collation_and_duplicate_shavings(self):
        occupied=[(80.50,102.25),(102.25,107.50),(107.50,129.25)]
        self.assertEqual(sub([(101,110.5)],occupied),[])
        self.assertEqual(sub([(99,134),(129,136)],occupied),[[Decimal("129.25"),Decimal(136)]])
        self.assertEqual(measure([(20,35),(30,51),(31,33)]),Decimal(31))

    def test_both_new_connector_formations(self):
        roads=mk_index()
        path=Path("examples/breakwater_r74/road_batch/connectors_spans.json")
        rows=runtime_claims([path])
        report=runtime_formation_audit(roads,rows)
        self.assertEqual(report["runtime_candidates"],2)
        self.assertEqual(report["station_issues"],[])
        self.assertEqual(report["pair_issues"],[])
        self.assertGreater(report["narrowest_pair_m"],.4)
        self.assertEqual(measure([row["hard_s_m"] for row in rows]),Decimal("39.50"))

    def test_synthetic_overlap_flags_old_opt_in_and_another_cut(self):
        rows=[
            dict(id="OverlapTrial",road="N01",section="dual",hard_s_m=[102.25,107.5]),
            dict(id="Duplicate",road="N01",section="right",hard_s_m=[102.25,107.5]),
        ]
        report=runtime_formation_audit(mk_index(),rows)
        self.assertEqual(len(report["station_issues"]),2)
        self.assertEqual(len(report["pair_issues"]),1)
        self.assertTrue(report["pair_issues"][0]["intersects"])

if __name__=="__main__":
    unittest.main()
