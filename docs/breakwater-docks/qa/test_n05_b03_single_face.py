import unittest
from n05_b03_single_face import cdt, lift, poly, run

class FaceTest(unittest.TestCase):
    def test_hole_remains_empty_and_lift_uses_original_plane(self):
        exterior = poly([(0, 0), (10, 0), (0, 10)])
        hole = poly([(1, 1), (2, 1), (2, 2), (1, 2)])
        mesh = cdt(exterior.Difference(hole))
        self.assertGreater(mesh.GetGeometryCount(), 3)
        self.assertAlmostEqual(sum(mesh.GetGeometryRef(i).GetArea()
                                   for i in range(mesh.GetGeometryCount())), 49, places=8)
        self.assertEqual(lift([[0, 0, 0], [10, 20, 0], [0, 30, 10]], 2, 3), [2, 13., 3])

    def test_reducer_protects_outside_and_vacates_inside(self):
        source = {"selected_faces":[{"face_index":0, "vertices":[
            [-197, .8, -39], [-192, .81, -39], [-197, .82, -34]]}],
            "tile_faces":1,"shape":"synthetic"}
        plan = {"slabs":[[[-195.5,0,-36.8],[-194.7,0,-36.8],[-194.7,0,-36.1],[-195.5,0,-36.1]]]}
        proof=run(plan,source)
        self.assertEqual(len(proof["changes"]), 1)
        self.assertEqual([w["retained_faces"] for w in proof["witnesses"]], [1,0])

if __name__ == "__main__":
    unittest.main()
