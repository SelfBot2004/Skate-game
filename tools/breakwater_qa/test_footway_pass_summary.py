import unittest
from footway_pass_summary import register_coverage


class FootwayEvidenceTests(unittest.TestCase):
    def fixture(self,a,b,axis="plan_chainage"):
        return dict(path_ids=["W6-B20"],added_footway_m=b-a,
                    coverage_intervals=[dict(path="W6-B20",limits_m=[a,b],axis=axis,credited_m=b-a)])

    def test_disjoint_shared_endpoint_only(self):
        seen={}
        register_coverage(seen,self.fixture(6,28))
        register_coverage(seen,self.fixture(28,34))
        self.assertEqual(2,len(seen["W6-B20"]))
        with self.assertRaisesRegex(ValueError,"Overlapping"):
            register_coverage(seen,self.fixture(27,29))

    def test_unknown_and_incompatible_coordinate_rejected(self):
        seen={}
        register_coverage(seen,self.fixture(6,28))
        with self.assertRaisesRegex(ValueError,"incompatible"):
            register_coverage(seen,self.fixture(51,58,"world_z"))
        seen={"W6-B20":None}
        with self.assertRaisesRegex(ValueError,"incompatible"):
            register_coverage(seen,self.fixture(51,58))

    def test_station_metres_must_match_interval_not_just_native_total(self):
        f=self.fixture(6.,18.)
        f["coverage_intervals"][0]["credited_m"]=f["added_footway_m"]=18.
        with self.assertRaisesRegex(ValueError,"Invalid station credit"):
            register_coverage({},f)
        with self.assertRaisesRegex(ValueError,"Invalid station credit"):
            register_coverage({},self.fixture(-.01,3.))
        register_coverage({},self.fixture(0.,3.))

    def test_reported_metres_distinct_from_projection_but_must_match_credit(self):
        f=self.fixture(236.5,253,"world_z")
        f["added_footway_m"]=17.02
        f["coverage_intervals"][0]["credited_m"]=17.02
        register_coverage({},f)
        f["added_footway_m"]=20.
        with self.assertRaisesRegex(ValueError,"credit"):
            register_coverage({},f)


if __name__ == "__main__":
    unittest.main()
