"""Replay W404 optional join triage. Run from the exact SkateLab checkout.

/usr/bin/python3 -B tools/breakwater_qa/w404_miter_priority.py
"""
import json
import math
from pathlib import Path
from held_footway_candidate_sweep import build_guard_index
from e05_pc18_approach_grade import macro
from e05_pc18_k307_grade_coupon import gradient
from next_road_spans import footprint_checks, get
from shipout_miter_screen import strip

def insert(w):
    # The two strips share their exact xz boundary at the outside corner.
    return strip((-436.75,90),(-439-w,90),(-1,0),w).Union(
           strip((-439,90+w),(-439,96),(0,1),w))

def pin(i,u):
    ctr=[(-436.75,90),(-439,90),(-439,96)][i]
    xz=[(-436.75,90-u),(-439-u,90-u),(-439-u,96)][i]
    return xz[0],macro(ctr)+.085-.012*u,xz[1]

def main():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
    w404=next(r for r in plan if r["id"]=="W404")
    assert w404["points"]==[[-392,-16],[-392,79],[-392,90],[-439,90],[-439,139]] and w404["width"]==2.5
    config=Path("examples/breakwater_r74/west_walk/west_walk_terrain.gd").read_text()
    assert all(s in config for s in ('["W404",112.,150.75,2.5]','["W404",159.,186.,2.5]',
                                       'const WALK_KERB_M := .125','const WALK_EDGE_M := .25',
                                       'const WALK_END_M := 1.','+.085-u*.012'))
    guards,land=build_guard_index(plan,get("R7_2_Traffic_and_Detail_Register.json"))
    excluded={"W404","W404EastArmFootway","W404WestArmFootway"}
    assert excluded <= guards.keys()
    area=insert(1.5)
    assert land.Contains(area)
    nearest=footprint_checks(area,[(k,v,v.GetEnvelope()) for k,v in guards.items()
                                   if k not in excluded],20.)
    assert nearest[0][0]>.60 and len(guards)>2500
    grades=[]
    for i in [0,1]:
        for l,h in [(-1.25,0),(0,1.25)]:
            a,b,c,d=pin(i,l),pin(i,h),pin(i+1,h),pin(i+1,l)
            for tri in [(a,b,c),(a,c,d)]:
                grades.append({"vertices_xyz":tri,"planar_grade_pct":100*math.hypot(*gradient(*tri))})
    assert max(x["planar_grade_pct"] for x in grades)<1.50
    print(json.dumps(dict(scope="GIS and deck-only mathematical grade screen; no feather, native fit, open route or metre credit",
          retained_verified_hard_m=[38.75,27.],
          candidate_gap_m=8.25,potential_closed_contiguous_m=74.,
          surveyed_stations_m=[150.75,153,159], centre_xyz=[pin(i,0) for i in range(3)],
          areas_m2={"clear":insert(1.25).GetArea(),"kerb":insert(1.375).GetArea(),"formation":area.GetArea()},
          checked_guards=len(guards)-len(excluded),excluded_same_owner_aliases=sorted(excluded),
          nearest_non_owner_m=nearest, candidate_faces=grades,
          old_outside_hold_stations_m=[112.22,185.78],
          internal_trial_only_hold_stations_m=[150.53,159.22]),indent=2))
if __name__=="__main__":main()
