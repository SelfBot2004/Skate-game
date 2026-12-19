"""Plan gate for additive, opt-in connector road ribbons. No openings."""
import argparse
import json
from pathlib import Path
from next_road_spans import (ADVISORY, CLEAR, CAP, LAYOUTS, footprint_checks,
                            geometry, get, line, point, polygon, registered_buffers, rect, site)

OUTPUT = Path("docs/breakwater-docks/qa/connector-road-batch.json")
RUNTIME = Path("examples/breakwater_r74/road_batch/connectors_spans.json")
WINDOWS = [
    ("N12", 16.75, 39.5, "left_walk"),
    ("N12", 46.25, 63.0, "right_walk"),
]
EVIDENCE = Path("docs/breakwater-docks/qa")

def read_evidence(n):
    return json.loads((EVIDENCE / f"{n}.json").read_text())

def live_pass4_footprints():
    expanded = {}
    for id, row in read_evidence("arrival-pause-pockets")["native"]["placements"].items():
        expanded[id]=rect(row["bounds_xz"])
    for row in read_evidence("n05-campus-furniture-native")["native"]["models"]:
        expanded[row["id"]]=rect(row["bounds"])
    for id, (a,b) in read_evidence("marine-repair-terrace")["native"]["native_bounds"].items():
        expanded[id]=rect([a[0],a[2],b[0],b[2]])
    for id, row in read_evidence("rail-platform-asset-clearance")["placements"].items():
        x,z=row["centre_xz_m"]
        # Inflate to an 8m group mask so a preflight cannot miss any actual
        # side ornament in these documented container/pallet-sized groups.
        expanded[id]=rect([x-8,z-8,x+8,z+8])
    expanded["Pass4Quarter"]=rect(read_evidence("h01-quarter-trial-footprint")["trial_xz_m"])
    # B26's three prefabs remained inside the surveyed building/service host.
    for id,x,z in [("FeederInspectionMast",-461.30,115.40),("SpareTerminationMast",-457.55,114.75),("IsolatedTestCabinet",-459.20,116.64)]:
        expanded[id]=rect([x-2,z-2,x+2,z+2])
    return expanded

def build():
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    profiles = {x["id"]: x["stations_m_x_z_y"] for x in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({x["id"]: x["stations_m_x_z_y"] for x in overlay["terrain_profile_overrides"]})
    staged = get("R74_Road_Staging_Public_Handoff.json")
    road_specs = {x["road"]: x for x in traffic["roads"]}
    buffers = registered_buffers(traffic)
    common = {}
    for rec in plan["items"]:
        if rec["layer"] not in ADVISORY:
            poly = site(rec)
            if poly and not poly.IsEmpty():
                common[rec["id"]] = poly if poly.IsValid() else poly.MakeValid()
    for rec in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(rec["ends"]):
            common[f'{rec["id"]}:{i+1}'] = line(ends).Buffer(.50, 16)
    for rec in traffic["junctions"]:
        common[rec["id"]] = point(rec["point_xz"]).Buffer(.75, 16)
    for rec in overlay["ground_stunt_assembly_register"]:
        common["R74:"+rec["id"]] = polygon(rec["envelope_polygon_xz"])
        if len(rec["access_link_xz"]) >= 2:
            common["R74-link:"+rec["id"]] = line(rec["access_link_xz"]).Buffer(.30,16)
    pass4=live_pass4_footprints()
    result, approved = [], []
    for road, start, end, style in WINDOWS:
        spec, profile = road_specs[road], profiles[road]
        a,b = start-CAP, end+CAP
        assert float(profile[0][0]) <= a < b <= float(profile[-1][0])
        assert not any(s["type"] == "hold" and a < s["to_m"] and b > s["from_m"] for s in spec["sections"])
        assert not any(a < row["s_m"][1]+CAP and b > row["s_m"][0]-CAP for row in staged.get(road, []))
        half = float(spec["width_m"])*.5
        plus, minus = LAYOUTS[style]
        ribbon = geometry(profile,a,b,half+plus,half+minus,.075)
        assert ribbon is not None, (road,start)
        reserves = common | buffers.get(road,{})
        near = footprint_checks(ribbon, [(k,v,v.GetEnvelope()) for k,v in reserves.items() if k != road], 4.)
        assert not near or near[0][0] >= CLEAR, (road,start,near[:4])
        closest_live=min((ribbon.Distance(g),id) for id,g in pass4.items())
        assert closest_live[0]>=CLEAR, (road,start,"Pass4 footprint collision",closest_live)
        for previous in approved:
            assert ribbon.Distance(previous) >= CLEAR, (road,start,"cross-lane ribbon conflict")
        approved.append(ribbon)
        result.append(dict(id=f"Connector{road}S{round(start*100):05}",road=road,
                           hard_s_m=[start,end], formation_s_m=[a,b], width_m=2*half,
                           negative_shoulder_m=minus,positive_shoulder_m=plus,
                           length_m=end-start,
                           nearest_live_pass4=dict(id=closest_live[1],clearance_m=round(closest_live[0],5)),
                           formation_m2=round(ribbon.GetArea(),5),
                           nearest_reserves=[dict(id=k,clearance_m=round(d,5)) for d,k in near[:4]]))
    return dict(state="PLAN_CLEARANCE_ONLY_CLOSED_ROAD_CANDIDATES",kept_plan_feature_count=len(common),
                required_clearance_m=CLEAR, ribbon_count=len(result),
                pass4_asset_masks=len(pass4),excluded_two_driveways={
                    "N10":"Entire 33.75m blocked even for kerbs-only by J12/P01 eastern lot reservation; requires vehicle aisle/parking and junction rework",
                    "N11":"Entire 12.50m blocked even for kerbs-only by J13/P02 visitor parking; requires adjoining aisle redesign"},
                total_hard_m=sum(x["length_m"] for x in result),spans=result)

if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a = p.parse_args()
    report = build()
    contents = json.dumps(report,indent=2)+"\n"
    runtime = {"spans": [
        dict(id=x["id"], road=x["road"], start_m=x["hard_s_m"][0], end_m=x["hard_s_m"][1],
             section=("dual" if x["positive_shoulder_m"] == x["negative_shoulder_m"]
                      else "left" if x["positive_shoulder_m"] > x["negative_shoulder_m"] else "right"))
        for x in report["spans"]]}
    runtime_contents = json.dumps(runtime,indent=2)+"\n"
    if a.verify and RUNTIME.read_text()!=runtime_contents:
        raise SystemExit("Connector runtime manifest differs")
    if not a.verify:
        RUNTIME.write_text(runtime_contents)
    if a.verify and OUTPUT.read_text()!=contents:
        raise SystemExit("Connector batch evidence differs")
    print(contents,end="")
