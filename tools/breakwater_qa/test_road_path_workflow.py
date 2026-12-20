import math
import unittest

from road_path_workflow import evidence_by_path, path_coverage, summarize


class RoadPathWorkflowTests(unittest.TestCase):
    record={"kind":"line","points":[[0,0],[0,4],[12,4]]}

    def interval(self,a,b,axis="plan_chainage",credited=None,path="WTEST"):
        return {"path":path,"axis":axis,"limits_m":[a,b],"credited_m":b-a if credited is None else credited}

    def fixture(self,report,*intervals):
        return {"native_report":report,"path_ids":sorted({r["path"] for r in intervals}),
                "coverage_intervals":list(intervals)}

    def test_disjoint_same_alignment_and_common_endpoint(self):
        evidence=evidence_by_path([
            self.fixture("first.json",self.interval(8,12),self.interval(1,4)),
            self.fixture("second.json",self.interval(4,6)),
        ])["WTEST"]
        row=path_coverage(self.record,evidence)
        self.assertEqual(row["verified_closed_preview_m"],9.)
        self.assertEqual(row["station_basis"],"plan_chainage")
        self.assertEqual(row["verified_station_intervals_m"],[[1,4],[4,6],[8,12]])
        self.assertEqual(row["unverified_station_intervals_m"],[[0,1],[6,8],[12,16]])
        self.assertEqual([r["native_report"] for r in row["native_fixture_evidence"]],
                         ["first.json","first.json","second.json"])

    def test_world_axis_is_not_a_station_axis(self):
        evidence=evidence_by_path([self.fixture("world.json",self.interval(236.5,253,"world_z",17.022557))])["WTEST"]
        row=path_coverage(self.record,evidence)
        self.assertEqual(row["verified_closed_preview_m"],17.022557)
        self.assertEqual(row["station_basis"],"native_evidence_not_stationed")
        self.assertIsNone(row["verified_station_intervals_m"])
        self.assertIsNone(row["unverified_station_intervals_m"])

    def test_no_evidence_does_not_assert_unbuilt_or_mapped_gap(self):
        row=path_coverage(self.record,[])
        self.assertEqual(row["verified_closed_preview_m"],0.)
        self.assertEqual(row["station_basis"],"no_native_evidence")
        self.assertIsNone(row["unverified_station_intervals_m"])
        self.assertEqual(row["native_fixture_evidence"],[])

    def test_unallocated_multi_path_and_single_path_credit(self):
        base={"added_footway_m":12.,"native_report":"length-only.json"}
        multi=evidence_by_path([dict(base,path_ids=["WTEST","SECOND"])])
        single=evidence_by_path([dict(base,path_ids=["WTEST"])])
        self.assertIsNone(path_coverage(self.record,multi["WTEST"])["verified_closed_preview_m"])
        self.assertEqual(path_coverage(self.record,single["WTEST"])["verified_closed_preview_m"],12.)
        self.assertIsNone(path_coverage(self.record,single["WTEST"])["unverified_station_intervals_m"])

    def test_inconsistent_station_evidence_leaves_gaps_unknown(self):
        for intervals in [[self.interval(1,16.02)],[self.interval(1,7,credited=5.9)],
                          [self.interval(1,7),self.interval(6,7)]]:
            with self.subTest(intervals=intervals):
                ev=evidence_by_path([self.fixture("bad.json",*intervals)])["WTEST"]
                row=path_coverage(self.record,ev)
                self.assertEqual(row["station_basis"],"native_station_evidence_inconsistent")
                self.assertIsNone(row["verified_station_intervals_m"])
                self.assertIsNone(row["unverified_station_intervals_m"])

    def test_actual_queue_keeps_shared_corridors_outside_path_count(self):
        queue=summarize()["paths"]
        rows={r["id"]:r for r in queue["by_path"]}
        shared={r["id"]:r for r in queue["shared_corridor_station_coverage"]}
        self.assertEqual(queue["count"],len(rows))
        self.assertTrue(shared.keys().isdisjoint(rows))
        self.assertEqual(set(shared),set(queue["shared_corridor_evidence_outside_path_register"]))
        self.assertEqual(shared["K3-04"]["layer"],"skate_routes")
        self.assertGreaterEqual(shared["K3-04"]["verified_closed_preview_m"],73.75)
        for interval in [[57.75,91.25],[103,133.5],[153,162.75]]:
            self.assertIn(interval,shared["K3-04"]["verified_station_intervals_m"])
        self.assertGreaterEqual(rows["W402"]["verified_closed_preview_m"],74.)
        self.assertEqual(rows["W6-B14"]["station_basis"],"native_evidence_not_stationed")
        credited=[r["verified_closed_preview_m"] for r in [*rows.values(),*shared.values()]]
        if None not in credited:
            self.assertTrue(math.isclose(sum(credited),queue["verified_new_standalone_m"],abs_tol=.001))


if __name__=="__main__":
    unittest.main()
