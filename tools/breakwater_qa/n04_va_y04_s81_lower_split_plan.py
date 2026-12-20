"""Exact A/T/B prism-footprint measurement for a two-face same-owner candidate."""
from fractions import Fraction
import json
import struct

from n04_va_y04_s81_lower_catchment import run as capture
from n04_va_y04_s81_relocated_rim import QA
from n04_va_y04_s81_strict_middle_exact import cross, cut, face, geom_area, ran


def packed(v):
    return struct.unpack("f",struct.pack("f",v))[0]


def inside(p,tri):
    return all(cross(a,b,p)*cross(*tri)>0 for a,b in zip(tri,tri[1:]+tri[:1]))


def run():
    report=capture()
    assert all(Fraction(o["positive_area_m2"])==0 for o in report["coverage_by_captured_owner"].values())
    original=(QA/"n04-va-y04-s81-lower-catchment-native.json")
    faces=json.loads(original.read_text())["native_triangles"]["MacroFormationCollision"]
    ia,it,ib=report["source_ids_in_wider"]
    old=faces[ib]
    b,a,c=old
    t=faces[it][1]
    assert a==faces[ia][1] and t==faces[ia][2] and b==faces[it][2]
    band=face([a,t,b])
    keep=[face(old)]
    fill=[[b,t,c],[t,a,c]]
    plan=list(map(face,fill))
    assert all(geom_area(tri)>0 for tri in plan)
    assert geom_area(cut(*plan))==0
    assert sum(geom_area(x) for x in plan)==geom_area(keep[0])+geom_area(band)
    assert sum(geom_area(cut(keep[0],x)) for x in plan)==geom_area(keep[0])
    assert sum(geom_area(cut(band,x)) for x in plan)==geom_area(band)
    # Uniform targets in X, keep only representably strict points of the narrow band.
    witnesses=[]
    for h in range(1,350):
        x=packed(a[0]+(b[0]-a[0])*h/350.)
        lo=a if x<t[0] else t
        hi=t if x<t[0] else b
        between=lo[2]+(hi[2]-lo[2])*(x-lo[0])/(hi[0]-lo[0])
        other=a[2]+(b[2]-a[2])*(x-a[0])/(b[0]-a[0])
        z=packed((between+other)*.5)
        pt=(ran(x),ran(z))
        if not inside(pt,band):
            continue
        ix=next(i for i,v in enumerate(plan) if inside(pt,v))
        tri=plan[ix]
        heights=list(map(lambda xyz:ran(xyz[1]),fill[ix]))
        y=sum(heights[i]*cross(tri[(i+1)%3],tri[(i+2)%3],pt)/cross(*tri) for i in range(3))
        witnesses.append(dict(xz=[x,z],expected_y=float(y)))
    assert witnesses
    return dict(scope="SAME_OWNER_COMPACT_CANDIDATE_ONLY",old_source_face=ib,old_triangle=old,
                new_triangles=fill,exact_added_area_m2=str(geom_area(band)),credit_m=0,
                witnesses=witnesses)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
