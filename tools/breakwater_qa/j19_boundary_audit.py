#!/usr/bin/env python3
"""Independently reconcile the existing J19 portals, preserved limits and road metres."""
import json
import math
from pathlib import Path
from road_additive_batch import D, measure, mk_index, nom, sub
from road_followup_audit import manifest_rows
from j17_preflight import authored_at, get, project

QA=Path("docs/breakwater-docks/qa")
ARMS={
    "north":("E03",28,69.75,28.16,69.59),
    "south":("E03",89.5,123.25,123.09,89.66),
    "east":("E05",12.25,27.75,27.59,12.41),
}
GAPS={"E03":(69.75,89.5),"E05":(0,12.25)}

def build():
    prior=json.loads((QA/"j19-mini-preflight.json").read_text())
    grade=json.loads((QA/"j19-shared-grade.json").read_text())
    rows=mk_index()
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    j=next(r for r in traffic["junctions"] if r["id"]=="J19")
    assert j["roads"]==["E03","E05"]
    heavy, _=manifest_rows()
    results={}
    datum={}
    for label,(road,lo,hi,outer,inner) in ARMS.items():
        data=prior["native_portals"][label]
        s=D(data["chainage"])
        profile=rows[road]["profile"]
        assert (lo,hi) in map(tuple,rows[road]["stages"]) and s in [D(lo),D(hi)],label
        assert sorted(data["native_caps"])==sorted([outer,inner]),label
        point,y=authored_at(profile,float(s))
        assert math.dist(point,data["xz"])<.001,label
        assert abs(y-data["sampled_portal_surface_y"]["0.0"])<.001,label
        results[label]=dict(road=road,fixture=data["fixture"],carried_forward_uncredited_hard_m=[lo,hi],
            exact_portal_station_m=float(s),native_xz=data["xz"],native_right_xz=data["native_right_xz"],
            native_inward_xz=data["inward_xz"],native_height_m=data["sampled_portal_surface_y"]["0.0"],
            inner_trial_cap_station_m=inner,preserve_exact_outer_cap_station_m=outer,
            clear_distance_inner_to_outer_cap_m=round(abs(inner-outer),5))
    for id,(lo,hi) in GAPS.items():
        b=rows[id]
        lane=[(lo,hi)]
        new=sub(lane,b["previously_built"]+heavy.get(id,[]))
        assert measure(new)==D(hi)-D(lo),id
        nonhold=sub(new,b["holds"])
        _delta,station,_y = project(b["profile"],j["point_xz"])
        datum[id]=dict(centerline_boundary_m=[lo,hi],theoretical_new_hard_m=nom(measure(new)),
            within_current_chainage_hold_m=nom(measure(new)-measure(nonhold)),
            not_in_chainage_hold_but_not_route_approved_m=nom(measure(nonhold)),
            surveyed_intersection_station_m=round(station,6))
    return dict(status="J19_WITNESS_ONLY_NO_NEW_ROUTE_OR_ASPHALT",shared_portals=results,gaps=datum,
        theoretical_centreline_length_sum_m=sum(x["theoretical_new_hard_m"] for x in datum.values()),
        nearer_assessment=dict(asphalt_area_m2=grade["preferred"]["asphalt_area_m2"],
            grade_max_pct=grade["preferred"]["grade"]["max_grade_pct"],
            kerb_walk_portal_witnesses=grade["held_pedestrian_interface_pins"]),
        limits=["E03 19.75m and E05 12.25m are survey chainage at the exact ports, not native work; 24.0m is expressly held.",
                "The three original asphalt arms must not be counted again. Preserve the three far/outside caps with identical shape, pose and swept stopping proof.",
                "A standalone closed QA may test the former inboard guards as removed/replaced only within its own assembly. Main scenes retain all holds.",
                "The grade fit has 11 pins per arm but does not supply an exact collision-vertex weld, a coplanar-free surface owner or the separate return sidewalk/kerb geometry.",
                "Angular panel fit, seam and skew diagnostics, actual vehicle swept paths, stock rider continuity and crossing/path native floor preservation are required before route approval."])

if __name__=="__main__":
    print(json.dumps(build(),indent=2))
