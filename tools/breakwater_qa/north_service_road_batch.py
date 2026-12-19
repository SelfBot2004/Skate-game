"""Plan gate for additive, opt-in northern road ribbons. No openings."""
import argparse
import json
from pathlib import Path
from math import floor
from next_road_spans import (ADVISORY, CLEAR, CAP, LAYOUTS, footprint_checks,
                            geometry, get, line, point, polygon, rect, registered_buffers, site)

OUTPUT = Path("docs/breakwater-docks/qa/north-service-road-batch.json")
RUNTIME = Path("examples/breakwater_r74/road_batch/north_service_phase2.json")
WINDOWS = [
    ("N01", 37., 44.5, "maintenance"),
    ("N02", 347.5, 355.25, "maintenance"),
    ("N02", 378., 384.25, "maintenance"),
    ("N03", 277.75, 286.75, "maintenance"),
]
LAYOUTS = LAYOUTS | {"maintenance": (.83,.83)}

def build():
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    survey = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    profiles = {x["id"]: x["stations_m_x_z_y"] for x in survey["road_profiles"]}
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
    for name in ["connectors","east","industrial","north","south"]:
        batch_file = RUNTIME.parent / (name+"_spans.json")
        for piece in json.loads(batch_file.read_text())["spans"]:
            lo,hi = piece["start_m"],piece["end_m"]
            rid = piece["road"]
            plus,minus = LAYOUTS[{"dual":"dual_walk","left":"left_walk","right":"right_walk","maintenance":"maintenance"}[piece["section"]]]
            half=road_specs[rid]["width_m"]*.5
            form=geometry(profiles[rid],lo-CAP,hi+CAP,half+plus,half+minus,.075)
            assert form is not None, piece["id"]
            common["Batch:"+piece["id"]]=form
            staged.setdefault(rid,[]).append({"s_m":[lo,hi]})
    land = polygon(plan["land_polygon"])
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
        assert land.Contains(ribbon), (road,start,"ribbon leaves coastline")
        coast_clearance = ribbon.Distance(land.Boundary())
        assert coast_clearance >= .50, (road,start,"ribbon too close to coastline",coast_clearance)
        g=survey["grid"]
        step,ox,oz=g["step"],g["x_origin"],g["z_origin"]
        l,r,n,t=ribbon.GetEnvelope()
        cells=0
        for j in range(floor((n-oz)/step),floor((t-oz)/step)+1):
            for i in range(floor((l-ox)/step),floor((r-ox)/step)+1):
                if ribbon.Intersection(rect((ox+i*step,oz+j*step,ox+(i+1)*step,oz+(j+1)*step))).GetArea() <= 1e-7: continue
                cells+=1
                assert 0<=i<g["x_count"]-1 and 0<=j<g["z_count"]-1, (road,start,"outside stock grid")
                assert all(g["rows_z_cols_x"][zz][xx] is not None for zz in (j,j+1) for xx in (i,i+1)),(road,start,"stock raster void")
        grade=max(abs((q[3]-p[3])/(q[0]-p[0])) for p,q in zip(profile,profile[1:]) if p[0]<b and q[0]>a)
        reserves = common | buffers.get(road,{})
        feature_shapes = [(k,v,v.GetEnvelope()) for k,v in reserves.items() if k != road]
        near = footprint_checks(ribbon, feature_shapes, 4.)
        walk_layouts = {}
        for variant in ("left_walk","right_walk","dual_walk"):
            ep,em = LAYOUTS[variant]
            walk = geometry(profile,a,b,half+ep,half+em,.075)
            walk_layouts[variant] = ([k for d,k in footprint_checks(walk,feature_shapes,CLEAR) if d<CLEAR]
                                     if walk is not None else ["INVALID_SECTION"])
        assert not near or near[0][0] >= CLEAR, (road,start,near[:4])
        for previous in approved:
            assert ribbon.Distance(previous) >= CLEAR, (road,start,"cross-lane ribbon conflict")
        approved.append(ribbon)
        result.append(dict(id=f"NorthService{road}S{round(start*100):05}",road=road,
                           hard_s_m=[start,end], formation_s_m=[a,b], width_m=2*half,
                           negative_shoulder_m=minus,positive_shoulder_m=plus,
                           length_m=end-start, formation_m2=round(ribbon.GetArea(),5),
                           coastline_clearance_m=round(coast_clearance,5), stock_raster_cells=cells, max_survey_grade_percent=round(grade*100,4),
                           nearest_reserves=[dict(id=k,clearance_m=round(d,5)) for d,k in near[:4]],
                           wider_footway_conflicts=walk_layouts))
    return dict(state="PLAN_CLEARANCE_ONLY_CLOSED_ROAD_CANDIDATES",kept_plan_feature_count=len(common),
                required_clearance_m=CLEAR, required_coastline_clearance_m=.50, ribbon_count=len(result),
                total_hard_m=sum(x["length_m"] for x in result),spans=result)

if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a = p.parse_args()
    report = build()
    contents = json.dumps(report,indent=2)+"\n"
    runtime = {"spans": [
        dict(id=x["id"], road=x["road"], start_m=x["hard_s_m"][0], end_m=x["hard_s_m"][1],
             section="maintenance")
        for x in report["spans"]]}
    runtime_contents = json.dumps(runtime,indent=2)+"\n"
    if a.verify and RUNTIME.read_text()!=runtime_contents:
        raise SystemExit("North runtime manifest differs")
    if not a.verify:
        RUNTIME.write_text(runtime_contents)
    if a.verify and OUTPUT.read_text()!=contents:
        raise SystemExit("North batch evidence differs")
    print(contents,end="")
