"""Offline B03 cut against actual float32 projected apron, not source outline."""
import itertools
import json
import struct
import subprocess
import sys

from n05_b03_apron_support_audit import QA, f32, point, poly, union, xz
from n05_b03_single_face import cdt_wkb, run as cut_tile


def neighbors(value):
    bits, = struct.unpack("I", struct.pack("f", value))
    return [struct.unpack("f", struct.pack("I", bits+d))[0] for d in (0,-1,1,-2,2)]


def run(plan, source):
    triangles, rejected, unrepresentable = [], [], []
    witness = []
    for i, column in enumerate(plan["rows"]):
        for j, row in enumerate(column):
            a,b,c,d = map(xz,(row[0][0],row[1][0],row[0][1],row[1][1]))
            for k, coords in enumerate(([a,b,c],[b,d,c])):
                g = poly(coords)
                if not g.GetArea():
                    rejected.append([i,j,k])
                    continue
                triangles.append(g)
                center = [sum(v)/3 for v in zip(*coords)]
                trial = [p for p in itertools.product(*map(neighbors,center)) if g.Contains(point(*p))]
                if not trial:
                    unrepresentable.append([i,j,k])
                    continue
                edge = g.Boundary()
                p = max(trial,key=lambda p: edge.Distance(point(*p)))
                witness.append((i,j,k,p,edge.Distance(point(*p))))
    support = union(triangles)
    assert not any(support.Intersects(point(*q)) for q in plan["controls"])
    assert all(support.Contains(point(*w[3])) for w in witness)
    cut = cut_tile({**plan, "controls": [tuple(map(f32,q)) for q in plan["controls"]]}, source, cutter=support, triangulate=cdt_wkb)
    # Quantify the necessary final conversion separately; this is not mounted evidence.
    mesh = cut.pop("changes")
    rounded = union(poly([xz(v) for v in face])
                    for row in mesh for face in row["new_faces"])
    exact = union(poly([(v[0],v[2]) for v in face])
                  for row in mesh for face in row["new_faces"])
    cut["replacement_faces"] = sum(len(row["new_faces"]) for row in mesh)
    cut["rounded_cutter_overlap_m2"] = rounded.Intersection(support).GetArea()
    cut["rounded_delta_m2"] = rounded.SymDifference(exact).GetArea()
    cut["rounded_original_exterior_witnesses_retained"] = [
        rounded.Intersects(point(*w["xz"])) for w in cut["witnesses"]]
    if "--mesh" in sys.argv:
        cut["changes"] = mesh
    if "--probes" in sys.argv:
        cut["strict_witnesses"] = witness
    sibling = next(w for w in witness if w[:3] == (62,0,1))
    return dict(scope="offline_true_float32_support_no_native_mount",
        positive_faces=len(triangles), source_protected_controls=len(plan["controls"]),
        degenerate_faces=rejected, no_local_representable_probe=unrepresentable,
        strict_witness_count=len(witness), min_strict_edge_clearance_m=min(w[4] for w in witness),
        residual_positive_sibling=sibling, cut=cut)


if __name__ == "__main__":
    plan = json.loads(subprocess.check_output([sys.executable,str(QA/"plan_n05_b03_curved_apron.py")]))
    print(json.dumps(run(plan,json.loads((QA/"n05-b03-local-source-faces.json").read_text())),indent=2))
