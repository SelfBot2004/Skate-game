"""2D feasible local facet pair, not the complete N04 walk splice."""
import json
import math
from pathlib import Path

from j17_preflight import polygon
from j19_surface_export import union

QA = Path("docs/breakwater-docks/qa")
LIMIT = .053


def face_terms(a, b, p):
    dx,dz = (b[k]-a[k] for k in (0,2))
    ux,uz = (p[k]-a[k] for k in (0,2))
    length = math.hypot(dx,dz)
    along = (b[1]-a[1])/length
    across = (dx*uz-dz*ux)/length
    center = a[1]+along*(dx*ux+dz*uz)/length
    assert abs(along) < LIMIT and abs(across) > 1e-8
    wing = abs(across)*math.sqrt(LIMIT**2-along**2)
    return center, wing, along, across


def build():
    pin=json.loads((QA/"n04-va-y04-s81-height-envelope.json").read_text())["test_coordinates"][-3:]
    spec=next(json.loads(s[1:]) for s in (QA/"n04-va-y04-s81-east-rim-reproducer.patch").read_text().splitlines()
              if s.startswith('+{"scope":"CLOSED_MIXED_S81_COUPON_ONLY"'))
    p=spec["rows"][-1][-2].copy()
    original=p[1]
    terms=[face_terms(a,b,p) for a,b in zip(pin,pin[1:])]
    low=max(c-w for c,w,_,_ in terms)
    high=min(c+w for c,w,_,_ in terms)
    assert low < high and original < low
    # Use the middle of the grade-safe intervals, not the exact limit.
    p[1]=(low+high)/2
    triangles=[[a[:3],b[:3],p] for a,b in zip(pin,pin[1:])]
    grades=[100*math.hypot(t,(p[1]-c)/w) for c,_,t,w in terms]
    assert max(grades) < 100*LIMIT
    plan=union(polygon([(x,z) for x,_,z in f]) for f in triangles)
    review=json.loads((QA/"n04-va-y04-s81-owner-cells.json").read_text())
    coverage={}
    for cell in review["cells"]:
        for owner, polys in cell["cut"].items():
            coverage.setdefault(owner,[]).extend(polygon(v[0]) for v in polys)
    by_owner={k:plan.Intersection(union(v)).GetArea() for k,v in coverage.items()}
    unassigned=plan.Difference(union(polygon(v[0]) for cell in review["cells"] for polys in cell["cut"].values() for v in polys)).GetArea()
    assert unassigned < 2e-7 and by_owner.get("N04Arm3RightFootway",0)<2e-7
    return {"scope":"PLAN_ONLY_LOCAL_TWO_FACETS_NOT_PERIMETER_OR_WALK_CONNECTION",
            "full_2d_graded_triangles":triangles,"triangle_grade_percent":grades,"max_grade_percent":max(grades),
            "original_authored_inner_y_m":original,"joint_inner_y_range_m":[low,high],
            "proposed_inner_shift_mm":1000*(p[1]-original),"owner_cut_areas_m2":by_owner,
            "footprint_m2":plan.GetArea(),"unassigned_area_m2":unassigned,"credit_m":0,
            "needs_actual_outer_perimeter_heights":True}


if __name__=="__main__":
    print(json.dumps(build(),indent=2,sort_keys=True))
