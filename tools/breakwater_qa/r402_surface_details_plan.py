"""GIS allowlist for unmarked, capped R402 street details."""
import argparse
import json
import math
from pathlib import Path
from j22_shared_approach import get, plan_shapes, point_on
from next_road_spans import polygon, line, point

OUT = Path("docs/breakwater-docks/qa/r402-street-details-plan.json")
PLACEMENTS = Path("examples/breakwater_r74/r402_details/placements.json")


def run():
    data = json.loads(PLACEMENTS.read_text())
    t = get("R7_2_Traffic_and_Detail_Register.json")
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    road = next(r for r in t["roads"] if r["road"]=="R402")
    assert road["sections"] == [{"from_m":0,"to_m":46.633,"type":"unmarked"}]
    assert not [r for r in t["centre_mark_candidates"] if r["road"]=="R402"]
    source = json.loads(Path("examples/breakwater_r74/road_batch/industrial_spans.json").read_text())["spans"]
    span = next(r for r in source if r["id"]=="R402Middle")
    profile=next(r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if r["id"]=="R402")
    guards={k:g for k,_,g in plan_shapes(plan) if k not in ("R402", "W402")}
    for c in t["physical_crossing_candidates"]:
        for i, segment in enumerate(c["ends"]):
            guards[f'{c["id"]}:{i+1}'] = line(segment).Buffer(6.,24)
    for j in t["junctions"]:
        guards[j["id"]]=point(j["point_xz"]).Buffer(8.,24)
    for q in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        guards["R74:"+q["id"]]=polygon(q["envelope_polygon_xz"])
        if len(q["access_link_xz"])>1:
            guards["R74-link:"+q["id"]]=line(q["access_link_xz"]).Buffer(.3,16)
    built={}
    results=[]
    for f in data["features"]:
        s,u,ds,du=(f[k] for k in ("s","u","half_s","half_u"))
        assert min(s-ds-span["start_m"], span["end_m"]-s-ds)>=1.5
        min_u,max_u=u-du,u+du
        assert (-3.49<min_u and max_u<3.49) if f["owner"]=="Carriageway" else (3.66<min_u and max_u<5.46)
        edge=math.ceil(2*ds/.025)
        ss=[s-ds+2*ds*i/edge for i in range(edge+1)]
        ar=polygon([point_on(profile,q,min_u)[0] for q in ss]+[point_on(profile,q,max_u)[0] for q in reversed(ss)])
        assert ar.IsValid()
        nearest=sorted((ar.Distance(g),k) for k,g in guards.items())
        assert nearest[0][0]>=.4
        assert all(ar.Distance(g)>=.05 for g in built.values())
        built[f["id"]]=ar
        results.append({"id":f["id"],"bounds_m":[s-ds,s+ds,min_u,max_u],"swept_footprint_m2":round(ar.GetArea(),5),
                        "site_clearance_m":{k:round(v,5) for v,k in nearest[:6]},
                        "PC36_buffer_clearance_m":round(ar.Distance(guards["PC36:1"]),5),
                        "PC40_buffer_clearance_m":round(ar.Distance(guards["PC40:1"]),5)})
    return {"status":"R402_UNMARKED_VISUAL_ONLY_HELD","chainage_m":[span["start_m"],span["end_m"]],
            "W402_treatment":"The signed +u walk supports one max 8mm visual utility lid. No collision, no narrow point.",
            "features":results}
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    txt=json.dumps(run(),indent=2)+"\n"
    if p.parse_args().verify and txt!=OUT.read_text():
        raise SystemExit("R402 report differs")
    print(txt,end="")
