"""Project and audit a TEMPORARY isolated W402 east approach fence, no route opening."""
import argparse
import json
import math
from pathlib import Path

from w402_lower_extension_screen import add, context, scale
from next_road_spans import get, polygon, footprint_checks, CLEAR

BOXES = (
    ("StemStop", 7.88, 8.06, -7.50, -4.50),
    ("OuterFence", 7.88, 13.75, -7.50, -7.32),
    ("InnerFence", 7.88, 10.93, -4.68, -4.50),
    ("NearReturn", 10.75, 10.93, -4.68, -1.50025),
    ("FarReturn", 13.57, 13.75, -7.50, -1.50025),
    ("MouthStop", 10.75, 13.75, -1.68025, -1.50025),
)
TURNS = (
    ("StemOuter", (8.50, -7.00), (7.40, -8.00), ["StemStop","OuterFence"]),
    ("StemInner", (8.50, -5.00), (7.40, -4.00), ["StemStop","InnerFence"]),
    ("OuterFar", (13.20, -6.90), (14.30, -8.00), ["OuterFence","FarReturn"]),
    ("InnerNear", (11.48, -5.10), (10.28, -4.08), ["InnerFence","NearReturn"]),
    ("NearMouth", (11.25, -2.05), (10.25, -1.00), ["NearReturn","MouthStop"]),
    ("FarMouth", (13.25, -2.05), (14.25, -1.00), ["FarReturn","MouthStop"]),
)


def macro_height(grid, world):
    x, z = [(p-grid[f"{k}_origin"])/grid["step"] for k,p in zip(("x","z"),world)]
    i, j = math.floor(x), math.floor(z)
    x, z = x-i, z-j
    rows=grid["rows_z_cols_x"]
    a,b,c,d=rows[j][i],rows[j][i+1],rows[j+1][i],rows[j+1][i+1]
    return a+(b-a)*x+(c-a)*z if x+z<=1 else d+(c-d)*(1-x)+(b-d)*(1-z)


def plan():
    a,v,_,_,_=context()
    ortho=(-v[1],v[0])
    grid=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]
    def height(s,u):
        return macro_height(grid, add(add(a,scale(s,v)),scale(u,ortho)))
    panels=[]
    for id,s0,s1,u0,u1 in BOXES:
        samples=[height(s0+(s1-s0)*i/64,u0+(u1-u0)*j/16)
                 for i in range(65) for j in range(17)]
        # Datum is a diagnostic height envelope, not a terrain owner or a fence foundation.
        panels.append(dict(id=id,bounds=[s0,s1,u0,u1],bottom_y=min(samples)-.16,
                           top_y=max(samples)+1.75,witness_y=max(samples)+.82))
    turns=[dict(id=id,a=a,b=b,adjacent=p, witness_y=max(height(*a),height(*b))+.82)
           for id,a,b,p in TURNS]
    return dict(axis_origin=a,forward=v,panels=panels,turns=turns)


def audit(native):
    _,_,_,guards,land=context()
    old=guards.pop("W402LowerFootway")
    index=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    if {p["id"] for p in native["panels"]}!={r[0] for r in BOXES}:
        raise ValueError("Missing actual native panel footprints")
    joined={}
    for row in native["panels"]:
        g=polygon([tuple(x) for x in row["footprint_xz"]])
        if not g.IsValid() or g.GetArea()<=0:
            raise ValueError("Invalid emitted panel")
        joined[row["id"]]=g
    rows=[]
    for id,g in joined.items():
        near=footprint_checks(g,index,6.)
        rows.append(dict(id=id,on_land=land.Contains(g),
                         minimum_registered_clearance_m=near[0][0] if near else None,
                         old_footway_overlap_m2=old.Intersection(g).GetArea(),
                         old_footway_clearance_m=old.Distance(g),nearest=[(k,v) for v,k in near[:4]]))
    welds=[dict(turn=name, overlap_m2=joined[arms[0]].Intersection(joined[arms[1]]).GetArea())
           for name,_,_,arms in TURNS]
    return dict(scope="emitted isolated physical fence footprint, not linked or opened",
                registered_guards=len(index),panels=rows,welds=welds,
                passed=not native["failures"] and all(
                    x["on_land"] and x["old_footway_overlap_m2"]==0 and
                    (x["minimum_registered_clearance_m"] is None or x["minimum_registered_clearance_m"]>=CLEAR)
                    for x in rows) and all(x["overlap_m2"]>0 for x in welds))


if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--audit", type=Path)
    opt=ap.parse_args()
    r=audit(json.loads(opt.audit.read_text())) if opt.audit else plan()
    print(json.dumps(r,indent=2,sort_keys=True))
    raise SystemExit(int(not r.get("passed", True)))
