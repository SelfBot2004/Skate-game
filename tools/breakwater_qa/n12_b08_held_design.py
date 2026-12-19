"""Exact N12 source-footprint and B08 access preflight; installs nothing."""
import argparse
import json
from pathlib import Path

from osgeo import ogr
from live_road_opportunities import vehicle_access_reserves
from next_road_spans import get, line, polygon, footprint_checks
from road_followup_audit import reserve_geometry

OUT = Path("docs/breakwater-docks/qa/n12-b08-held-access-plan.json")


def union_rings(rings):
    multi = ogr.Geometry(ogr.wkbMultiPolygon)
    for ring in rings:
        p = polygon([(v[0], v[-1]) for v in ring])
        if p.GetArea() > 1e-10:
            assert p.IsValid()
            multi.AddGeometry(p)
    g = multi.UnionCascaded()
    assert g is not None and g.IsValid() and not g.IsEmpty()
    return g


def overlap(a,b):
    g=a.Intersection(b)
    return g.GetArea() if g.GetDimension() == 2 else 0.


def proof(raw):
    base,expanded,land=reserve_geometry()
    report=base|expanded["N12"]
    report.pop("N12")
    protected=["W6-B08","ACC-B08"]
    traffic=get("R7_3_Whole_Map_Corrections.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    gates=vehicle_access_reserves(overlay,traffic)
    assignment=next(x for x in get("Breakwater_Docks_R7_1_Building_Parking_Register.json")
                    ["building_allocations"] if x["building"]=="B08")
    master={x["id"]:x for x in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]}
    assert all(master[k]["width"]==2 for k in protected)
    assert "VA-B08" not in gates and assignment["personnel_entrance"]=="ACC-B08"
    assert assignment["parking_assignment"]=="P73"
    # The source W6 line doubles back over part of its approach at the
    # common ACC node. Its reserve is protected as a polygon, not meshed twice.
    walk_axis=line(master["W6-B08"]["points"])
    assert not walk_axis.IsSimple()
    source=raw["hard_asphalt_triangles_xyz"]
    asphalt=union_rings([source[i:i+3] for i in range(0,len(source),3)])
    formation=union_rings(raw["formed_rings_xyz"])
    assert land.Contains(formation)
    conflicts={}
    for k in protected:
        g=report[k]
        conflicts[k]={"asphalt_clear_m":round(asphalt.Distance(g),6),
                      "asphalt_overlap_m2":round(overlap(asphalt,g),6),
                      "formation_overlap_m2":round(overlap(formation,g),6)}
    assert conflicts["W6-B08"]["asphalt_clear_m"]==0.
    assert conflicts["W6-B08"]["asphalt_overlap_m2"]==0.
    assert all(d["formation_overlap_m2"]>.10 for d in conflicts.values())
    # The surveyed through lane itself does not overlap, but its normal
    # shoulder/terrain tie collides. Current hold panels stay in place.
    cap_clear={}
    for r in raw["existing_planned_physical_caps"]:
        p=polygon(r["footprint"])
        distances={k:round(p.Distance(report[k]),6) for k in protected+["J08","J09"]}
        assert min(distances.values())>=.40
        cap_clear[r["id"]]={"s_m":r["station"],"terminal_s_m":r["terminal"],
                            "width_m":round(r["width_m"],6),"reserve_clearance_m":distances}
    node=next(x for x in raw["walk_grade_samples"] if x["xz"]==[-111.5,309.5])
    installed_end=next(x for x in raw["walk_grade_samples"] if x["xz"]==[-114.5,308.])
    st=next(r for r in raw["grade"] if r["s"]==42.7)
    assert st["right_xz"]==[0.,1.] and round(st["axis_xyz"][2],4)==314.
    curb_y,edge_y=st["y"][1],st["y"][3]
    low_z=314.-3.16
    curb_run=low_z-node["xz"][1]
    pedestrian_grade=abs(node["w6_raised_deck_y_if_extended"]-curb_y)/curb_run
    vehicle_grade=abs(node["w6_raised_deck_y_if_extended"]-edge_y)/(311.-node["xz"][1])
    assert pedestrian_grade<.05 and vehicle_grade>.10
    foot=polygon([(-112.5,309.5),(-110.5,309.5),(-110.5,low_z),(-112.5,low_z)])
    safe={k:v for k,v in (report|gates).items() if k not in protected}
    third_party=footprint_checks(foot,[(k,g,g.GetEnvelope()) for k,g in safe.items()],6.)
    assert not third_party or min(d for d,_ in third_party)>=.40
    return {"scope":"Source-only closed N12/B08 coordination; no staged road, no installed shared access and no counted growth.",
            "new_road_credit_m":0,
            "examined_gap_s_m":[39.5,46.25],
            "verified_source_road_width_m":6.,
            "vehicle_corridor_registered_for_B08":False,
            "vehicle_width_m":None,
            "B08_mapped_parking_assignment":{"id":"P73","registered_straight_line_distance_m":assignment["parking_distance_screen_m"]["P73"]},
            "asphalt_native_cut_m2":round(asphalt.GetArea(),6),
            "formation_native_cut_m2":round(formation.GetArea(),6),
            "native_interference":conflicts,
            "existing_physical_stop_specs_held":cap_clear,
            "pedestrian_only_interface_plan":{
                "W6_built_end_center_xz":installed_end["xz"],
                "W6_built_end_model_y":round(installed_end["w6_raised_deck_y_if_extended"],6),
                "ACC_W6_common_node_xz":node["xz"],
                "common_node_model_deck_y":round(node["w6_raised_deck_y_if_extended"],6),
                "overlapping_W6_backtrack_requires_single_owner":True,
                "carriageway_curb_side_interface_xz":[-111.5,low_z],
                "road_native_kerb_top_y":round(curb_y,6),"native_asphalt_edge_y":round(edge_y,6),
                "nominal_connector_width_m":2.,"curb_transition_run_m":round(curb_run,6),
                "linear_pedestrian_to_kerb_grade_pct":round(100*pedestrian_grade,6),
                "direct_pedestrian_to_asphalt_grade_pct":round(100*vehicle_grade,6),
                "other_clearances_m":{k:round(d,6) for d,k in third_party}},
            "floor_ownership_required":{
                "N12_6m_through_asphalt":"One RoadBatch carriageway owner; no pedestrian overlay.",
                "W6_B08_and_ACC_B08":"Keep installed W6 geometry exact up to x=-114.5. Future single pedestrian deck owns the shared node and stops at matched kerb.",
                "world_substrate":"Trim the local N12 shoulder feather and any overlapping macro floor to the new deck contour before installing either owner.",
                "vehicle_crossing":"Held; requires surveyed door, independent corridor width and a single crossing-grade owner with a pedestrian-priority design."}}


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("export_log",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    mark="N12_B08_LEAN "
    src=next(s[len(mark):] for s in a.export_log.read_text().splitlines() if s.startswith(mark))
    result=json.dumps(proof(json.loads(src)),indent=2)+"\n"
    if a.verify and OUT.read_text()!=result:
        raise SystemExit("N12 B08 held design evidence changed")
    print(result,end="")
