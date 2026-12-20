import unittest

from j17_preflight import polygon
from n04_va_y04_s81_hard_rim import FEATHER, segments, xz


class HardRimTest(unittest.TestCase):
    def test_hard_lock_and_feather_overgrade_remain_distinct(self):
        hard = [(0., .1, 0.), (1., .12, 0.), (1., .12, 1.)]
        feather = [(1., .12, 0.), (2., .22, 0.), (1., .12, 1.)]
        source = [(k, 0, f, polygon(list(map(xz, f))))
                  for k, f in [('Footway', hard), (FEATHER, feather)]]
        rows = list(segments([(0., 0.), (2., 0.)], source))
        self.assertEqual([r['owner'] for r in rows], ['Footway', FEATHER])
        self.assertAlmostEqual(rows[0]['slope_percent'], 2.)
        self.assertAlmostEqual(rows[1]['slope_percent'], 10.)

    def test_touching_faces_prioritize_unaltered_hard_edge(self):
        hard = [(0., 0., 0.), (1., 0., 0.), (0., 0., -1.)]
        feather = [(0., .01, 0.), (1., .02, 0.), (0., .01, 1.)]
        source = [(k, 0, f, polygon(list(map(xz, f))))
                  for k, f in [('Footway', hard), (FEATHER, feather)]]
        row, = segments([(0., 0.), (1., 0.)], source)
        self.assertEqual(row['owner'], 'Footway')
        self.assertEqual(row['height_m'], [0., 0.])


if __name__=='__main__':
    unittest.main()
