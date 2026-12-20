import copy
import json
import unittest
from decimal import Decimal

from j08_compare_hosts import EXPECTED, compare, read_marker


class IndependentHosts(unittest.TestCase):
    def setUp(self):
        state = {
            "capture_id": "source-and-patches-plus-engine",
            "cap_state": {"old cap": [1, 2, 3]},
            "floor_state": [[s, u, ["original", Decimal("0.074123")]]
                            for s, u in EXPECTED],
        }
        self.baseline = state
        self.candidate = dict(copy.deepcopy(state), errors=[], checks=393,
                              cap_hits=84, native_cut_vertices_xz=[[1, 2]])

    def test_exact_checkpoint(self):
        self.assertEqual(compare(self.candidate, self.baseline), [])

    def test_precision_is_not_rounded_away(self):
        self.candidate["floor_state"][47][2][1] += Decimal("0.000000000001")
        self.assertIn("retained outside or upstream floor 47",
                      compare(self.candidate, self.baseline)[0])

    def test_missing_checkpoint_rejected(self):
        self.candidate["floor_state"].pop()
        self.assertIn("incomplete exterior station array",
                      compare(self.candidate, self.baseline))

    def test_cap_collision_change_rejected(self):
        self.candidate["cap_state"]["old cap"].pop()
        self.assertIn("exact original cap old cap",
                      compare(self.candidate, self.baseline))

    def test_incomplete_native_candidate_rejected(self):
        self.candidate["cap_hits"] -= 1
        self.candidate["native_cut_vertices_xz"].clear()
        self.assertEqual(len(compare(self.candidate, self.baseline)), 2)

    def test_different_checkout_rejected(self):
        self.candidate["capture_id"] = "different"
        self.assertIn("missing or mismatched", compare(self.candidate, self.baseline)[0])

    def test_marker_deserialization_is_decimal(self):
        self.assertEqual(read_marker('J08_BASELINE {"f":0.9000000000000001}',
                                     "J08_BASELINE")["f"], Decimal("0.9000000000000001"))

    def test_duplicate_marker_rejected(self):
        with self.assertRaises(ValueError):
            read_marker("\n".join(["J08_BASELINE " + json.dumps({})] * 2), "J08_BASELINE")


if __name__ == "__main__":
    unittest.main()
