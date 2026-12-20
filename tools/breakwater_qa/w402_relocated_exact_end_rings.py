"""Relocated W402 packed-grade and original end coverage screen; no macro seam claim."""
import argparse
import json
import math
import struct
from pathlib import Path
import w402_relocated_mouth_grade as grade
from w402_lower_extension_screen import context,footprint_checks,union


def f32(n):
    return struct.unpack('f',struct.pack('f',n))[0]

def projected(points):
    return [(f32(p[0]),f32(p[2])) for p in points]

def build():
    model=grade.screen(result_with_mesh=True)
    source=json.loads(grade.SOURCE.read_text())["triangles"]
    old_offsets=set(v["offset_m"] for fs in source.values() for f in fs for v in f["v"]
                    if -1.50<=v["offset_m"]<=-1.25)
    columns=sorted(set([-4.5+.0625*j for j in range(53)]) | old_offsets)
    rows=model["profile_rows"]
    rings=[]
    for k,row in enumerate(rows):
        rings.append([(u,p) for u,p in zip(columns,row) if not
                      (k in (0,len(rows)-1) and -1.5<u<-1.25 and u not in old_offsets)])
    mesh=[]
    for r0,r1 in zip(rings,rings[1:]):
        a=b=0
        while a<len(r0)-1 or b<len(r1)-1:
            na=r0[a+1][0] if a<len(r0)-1 else math.inf
            nb=r1[b+1][0] if b<len(r1)-1 else math.inf
            p=r0[a][1];q=r1[b][1]
            if nb<na:
                mesh.append([p,q,r1[b+1][1]])
                b+=1
            elif na<nb:
                mesh.append([p,q,r0[a+1][1]])
                a+=1
            else:
                mesh.append([p,q,r1[b+1][1]])
                mesh.append([p,r1[b+1][1],r0[a+1][1]])
                a+=1;b+=1
    model["candidate_faces"]=mesh
    return model

def audit(model):
    source=json.loads(grade.SOURCE.read_text())["triangles"]
    original=lambda keys:union([projected([w["xyz"] for w in tr["v"]]) for k in keys for tr in source[k]])
    footprint=union([projected(f) for f in model["candidate_faces"]])
    replacement=original(("SouthTie","SouthKerb"))
    retain=original(("Pavement",))
    _,_,_,guards,land=context()
    guards.pop("W402LowerFootway")
    near=footprint_checks(footprint,[(key,geom,geom.GetEnvelope()) for key,geom in guards.items()],6.)
    worst=0.
    for f in model["candidate_faces"]:
        a,b,c=[[f32(x) for x in p] for p in f]
        e=[q-p for p,q in zip(a,b)];g=[q-p for p,q in zip(a,c)]
        n=(e[1]*g[2]-e[2]*g[1],e[2]*g[0]-e[0]*g[2],e[0]*g[1]-e[1]*g[0])
        worst=max(worst,math.hypot(n[0],n[2])/abs(n[1]))
    overlap=footprint.Intersection(retain).GetArea()
    residual=replacement.Difference(footprint).GetArea()
    return dict(scope="NATIVE_BUFFER_F32_PROJECTION_ONLY",exact_original_rings=len(model["deck_edge_ring"]),
                native_input_faces=len(model["candidate_faces"]),protected_pavement_overlap_m2=overlap,
                old_replacement_uncovered_m2=residual,max_f32_face_grade_ratio=worst,
                minimum_guard_clearance_m=near[0][0],guards=len(guards),on_land=bool(land.Contains(footprint)),
                strictly_passed_projection=overlap==0. and residual==0. and worst<=.053 and near[0][0]>=.40)

if __name__=="__main__":
    cli=argparse.ArgumentParser()
    cli.add_argument("--payload",type=Path)
    cli.add_argument("source",type=Path)
    args=cli.parse_args()
    grade.SOURCE=args.source
    model=build()
    r=audit(model)
    if args.payload:args.payload.write_text(json.dumps(model,separators=(",",":"))+"\n")
    print(json.dumps(r,indent=2))
    raise SystemExit(int(not r["strictly_passed_projection"]))
