import unittest

from j21_joint_owner_proof import check


class J21JointOwnerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.report = check()

    def test_unconnected_full_width_cannot_add_six_metres(self):
        candidate = self.report["north_e06_candidate_ends_with_standard_feather"]["61.75"]
        self.assertGreater(candidate["full_width"]["J21"][1],48.)
        self.assertGreater(candidate["legacy_verge"]["J21"][1],40.)
        self.assertGreater(candidate["full_width"]["P72"][1],1.9)
        self.assertEqual(self.report["ordinary_new_hard_m"],0.)

    def test_keep_w3_10_and_crossing_as_explicit_owners(self):
        parts = self.report["joint_partition_m2"]
        self.assertGreater(parts["W3_10_protected_noncarriageway"],20.)
        self.assertGreater(parts["PC34_shared_interface"],18.)
        self.assertEqual(parts["maximum_pairwise_area_overlap"],0.)
        self.assertEqual(parts["unallocated_area"],0.)
        self.assertEqual(parts["unplanned_walk_over_asphalt_outside_PC34"],0.)


if __name__ == "__main__":
    unittest.main()
