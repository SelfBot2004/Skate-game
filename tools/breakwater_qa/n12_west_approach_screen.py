"""Mirror exact Hermite/taper plan screen; does not count metreage without Godot."""
import json
import math
from pathlib import Path
from road_followup_audit import reserve_geometry,mk_index
from next_road_spans import footprint_checks,polygon

R=mk_index()["N12"]
PROFILE=R["profile"]
WIDTH=R["width_m"]/2
LO=11.25-1.25
HI=39.5+1.25

def center(s):
    for i in range(1,len(PROFILE)):
        a,b=PROFILE[i-1],PROFILE[i]
        if s>b[0] and i<len(PROFILE)-1: continue
        ds=b[0]-a[0]
        t=max(0,min(1,(s-a[0])/ds))
        old=PROFILE[max(0,i-2)]
        nxt=PROFILE[min(i+1,len(PROFILE)-1)]
        return [(2*t**3-3*t*t+1)*a[k]+(t**3-2*t*t+t)*(b[k]-old[k])*ds/(b[0]-old[0])
            +(-2*t**3+3*t*t)*b[k]+(t**3-t*t)*(nxt[k]-a[k])*ds/(nxt[0]-a[0]) for k in (1,2)]

def side(s):
    a,b=center(s-.12),center(s+.12)
    d=(a[1]-b[1],b[0]-a[0])
    return tuple(x/math.hypot(*d) for x in d)

def outline(lo,taper):
    l,r=[],[]
    for i in range(round((HI-lo)*40)+1):
        s=lo+i/40
        c,d=center(s),side(s)
        t=max(0,min(1,(s-15.)/1.75)) if taper else 1.
        left=WIDTH+.83+1.78*t**3*(10+t*(-15+6*t))
        l.append(tuple(x+z*left for x,z in zip(c,d)))
        r.append(tuple(x-z*(WIDTH+.83) for x,z in zip(c,d)))
    return polygon(l+r[::-1])

core,widened,land=reserve_geometry()
features=core|widened["N12"]
features.pop("N12",None)
items=[(k,g,g.GetEnvelope()) for k,g in features.items()]
f=outline(LO,True)
assert f.IsValid() and land.Contains(f)
dist=footprint_checks(f,items,6.)
assert dist[0][0]>.4
assert any(d<.4 for d,_ in footprint_checks(outline(LO-.50,True),items,.4))
assert outline(LO,False).Intersects(features["L-N03-12"])
row=json.loads(Path("examples/breakwater_r74/n12_west_approach/connector_spans.json").read_text())["spans"][0]
assert row["road"]=="N12" and [row["start_m"],row["end_m"]]==[11.25,39.5]
print(json.dumps(dict(scope="Exact mirrored station and formation plan screen; native geometry and holds checked independently.",
                       source_road=row,full_native_width_m=R["width_m"],formation_s_m=[LO,HI],added_exact_s_m=[11.25,16.75],
                       distance_m={n:round(d,6) for d,n in dist},
                       negative_controls=["Full historic footway conflicts with L-N03-12 near the lower end","Start advanced by another 0.50m fails N03 clearance"]),indent=2))
