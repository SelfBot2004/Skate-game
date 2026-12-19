#!/usr/bin/env python3
"""Industrial corridor completion decision on the archived R7.4 survey, no openings."""
import json
import math
from pathlib import Path
from road_completion_inventory import work_index
from road_additive_batch import D, measure, nom, sub
from road_followup_audit import QA, reserve_geometry
from next_road_spans import CLEAR, geometry, footprint_checks, line, polygon
from j17_preflight import authored_at, get, project

CONFLICTS={
    "J22":dict(branch="R402",through=(98.75,123.75),side=(0,19.25),
        paired_crossings=("PC36","PC40"),protected=("W404","K5-02"),
        sequence=[
            "Retain R401 north and south cap faces and the R402 outer cap; do not design straight-through J22 in isolation.",
            "One drawing for the crown breaklines, PC36/PC40 walk and skate return grades and environmental runoff. Preserve both surveyed path endpoints.",
            "Use lane-based inbound/outbound rigid freight swept proof, sightlines and hold controls. Prior van-only plan pass is insufficient.",
            "Cut one native owner, preserve old portal elevations, and test continuous centre/edge floors plus retained outer gates before any release."]),
    "J25":dict(branch="R405",through=(318.75,360),side=(0,57.75),paired_crossings=("PC44","PC45"),
        protected=("K5-06","K5-07","ENV-WT5-07","PC46"),
        sequence=[
            "Treat R401/R405 hard-asphalt overlap as a shared entry corridor, not dual colliders. Keep R401 trunk widths and both old end caps until a separate fixture.",
            "Solve station/curb/crown and grade for the shared entry with portal march. Use a discernible paired merge/turn layout before touching the repair terrace spur.",
            "Fit PC45 and PC44 as two protected crossings on the shared R405 approach. Keep K5-06/K5-07 and WT5-07 access; no shorter corridor by clipping protection buffers.",
            "Keep downstream PC46 and J24 separate. Run lane-based freight swept tests, native single-floor and protected controls, then strict stock rider passes before opening."]),
}

def route_box(roads, road, interval, edge):
    a,b=interval
    p=roads[road]
    h=p["width_m"]*.5+edge
    return geometry(p["profile"],a,b,h,h,.10)

def visit():
    roads,_=work_index()
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    points={x["id"]:x for x in traffic["junctions"]}
    crossings={x["id"]:x for x in traffic["physical_crossing_candidates"]}
    common,widened,_land=reserve_geometry()
    area=[]
    for name,c in CONFLICTS.items():
        scope=[]
        t,b=c["through"],c["side"]
        h=route_box(roads,"R401",t,0.)
        a=route_box(roads,c["branch"],b,0.)
        j=points[name]
        for route,ends in (("R401",t),(c["branch"],b)):
            r=roads[route]
            _near,station,_sample=project(r["profile"],j["point_xz"])
            xy,height=authored_at(r["profile"],station)
            area_left=sub([ends],r["all_prior"])
            hold_delta=measure(area_left)-measure(sub(area_left,r["holds"]))
            scope.append(dict(road=route,exact_missing_control_interval_m=list(ends),
                surveyed_junction_projection_m=round(station,6),surveyed_y_at_projection_m=round(height,7),
                distance_from_declared_junction_m=round(math.dist(xy,j["point_xz"]),7),
                candidate_raw_m=nom(measure(area_left)),held_chainage_m=nom(hold_delta)))
        pair=[crossings[id] for id in c["paired_crossings"]]
        buffers=[line(x["ends"][0]).Buffer(6.,24) for x in pair]
        hard_peers={}
        if a is not None and h is not None:
            for id in c["protected"]:
                g=common.get(id)
                if g is None:continue
                hard_peers[id]=dict(R401_m2=round(h.Intersection(g).GetArea(),6),
                                      branch_m2=round(a.Intersection(g).GetArea(),6))
        area.append(dict(junction=name,center_xz=j["point_xz"],priority=j["priority"],yielding=j["yielding"],
            status="REGULATED_SURVEY_HOLDS_NO_NATIVE_JOIN",
            scope=scope,shared_asphalt_overlap_m2=round(a.Intersection(h).GetArea(),6) if a is not None and h is not None else None,
            protected_footprint_hard_overlap=hard_peers,paired_crossings=[
                dict(id=x["id"],road=x["road"],station_m=x["chainage_m"],preserves=x["routes"]) for x in pair],
            crossing_station_difference_m=round(abs(pair[1]["chainage_m"]-pair[0]["chainage_m"]),6),
            crossing_protection_shared_area_m2=round(buffers[0].Intersection(buffers[1]).GetArea(),6),
            sequencing=c["sequence"]))
    invalid=[]
    for road,a,b in (("R401",408.,412.5),("R402",32.75,40.25)):
        config=roads[road]
        outcomes={}
        for section,excess in (("full_dual",2.61),("maintenance",.83),("asphalt_only",0.)):
            w=config["width_m"]*.5+excess
            g=geometry(config["profile"],a,b,w,w,.075)
            outcomes[section]=g is not None
        invalid.append(dict(road=road,hard_gap_s_m=[a,b],nominal_polygon_valid=outcomes,
            decision="Re-survey signed arc radii and fit constant-width curve with exact old portals; do not fan or auto-merge self-intersecting offset ribbons."))
    return dict(status="JOINT_CLOSURES_STILL_HELD",junctions=area,invalid_nominal_curves=invalid,
        limits="Hard polygons from Hermite station profile and registered cross section. These are raw work areas. No grading, traffic, native weld, or new mileage claim.")

if __name__=="__main__":
    print(json.dumps(visit(),indent=2))
