"""Find a witness that remains strictly inside the same apron face in float32."""
import itertools
import json
import struct
import subprocess
import sys
from n05_b03_apron_support_audit import QA, f32, point, poly, xz

RESIDUAL = (-195.02760314941406, -36.39659118652344)

def rounded_centroid(face):
    return tuple(f32(f32(f32(a+b)+c)/3.) for a,b,c in zip(*face))

def neighbors(x):
    assert x < 0
    bits, = struct.unpack("I", struct.pack("f", x))
    return [struct.unpack("f", struct.pack("I",bits+d))[0] for d in (0,-1,1,-2,2)]

def run(plan):
    matches = []
    degenerate = []
    index = {}
    for i,column in enumerate(plan["rows"]):
        for j,row in enumerate(column):
            a,b,c,d = map(xz,(row[0][0],row[1][0],row[0][1],row[1][1]))
            for k,face in enumerate(([a,b,c],[b,d,c])):
                index[i,j,k] = face
                if not poly(face).GetArea():
                    degenerate.append([i,j,k])
                if rounded_centroid(face) == RESIDUAL:
                    matches.append((i,j,k,face))
    assert len(matches)==1
    i,j,k,face = matches[0]
    g=poly(face)
    assert not g.Contains(point(*RESIDUAL))
    exact = tuple(sum(v)/3. for v in zip(*face))
    assert g.GetArea() == 0 and not g.Contains(point(*exact))
    adjacent = index[i,j,1-k]
    h = poly(adjacent)
    centre = tuple(sum(v)/3. for v in zip(*adjacent))
    trials = [p for p in itertools.product(*(neighbors(x) for x in centre)) if h.Contains(point(*p))]
    best = max(trials, key=lambda p: h.Boundary().Distance(point(*p)))
    return dict(scope="offline_float32_witness_only", degenerate_face_indices=degenerate,
                slab_row_face=[i,j,k], vertices_xz=face, area_m2=g.GetArea(),
                original_rounded_xz=RESIDUAL, exact_centroid_xz=exact,
                adjacent_positive_area_face_index=[i,j,1-k], adjacent_area_m2=h.GetArea(),
                adjacent_selected_witness_xz=best, adjacent_selected_boundary_clearance_m=h.Boundary().Distance(point(*best)))

if __name__=="__main__":
    raw=subprocess.check_output([sys.executable,str(QA/"plan_n05_b03_curved_apron.py")])
    print(json.dumps(run(json.loads(raw)),indent=2))
