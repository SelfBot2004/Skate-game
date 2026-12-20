from fractions import Fraction as Q
import unittest

from w402_east_macro_edge_lattice import nearest_on_edges, segment_lattice

X, Z = Q(1, 32768), Q(1, 65536)
ORIGIN = (Q(-375), Q(141))


def point(i, j):
    return ORIGIN[0] + i * X, ORIGIN[1] + j * Z


class EdgeLatticeTest(unittest.TestCase):
    def test_anisotropic_primitive_segment_has_only_endpoints(self):
        edge = (point(0, 0), point(23, 19))
        self.assertEqual(segment_lattice(edge)[0], 1)
        query = point(Q(17, 2), Q(7))
        self.assertEqual(nearest_on_edges(query, [edge])[:2], (edge[0], 2))

    def test_common_subsegment_and_exact_nearest(self):
        self.assertEqual(nearest_on_edges(point(10, 8), [
            (point(0, 0), point(14, 21)), (point(4, 6), point(10, 15))
        ])[:2], (point(8, 12), 4))

    def test_vertical_and_reversed(self):
        edge = (point(0, 20), point(0, 0))
        self.assertEqual(nearest_on_edges(point(0, Q(173, 10)), [edge])[:2], (point(0, 17), 21))

    def test_non_collinear_nonrepresentable(self):
        edge = (point(0, 0), point(10, 10))
        self.assertIsNone(nearest_on_edges(point(Q(3, 2), Q(3, 2)), [
            edge, (point(3, 0), point(0, 3))
        ])[0])

    def test_binade_crossing_fails_closed(self):
        with self.assertRaises(ValueError):
            segment_lattice(((Q(-257), Q(140)), (Q(-255), Q(141))))
