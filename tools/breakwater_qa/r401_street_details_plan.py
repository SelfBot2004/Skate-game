"""Check the R7.2 centre-dash candidates and existing R401 south detail zones."""
import argparse
import json
from pathlib import Path
from j22_shared_approach import get, plan_shapes, point_on
from next_road_spans import line, point, polygon

TARGET = Path("docs/breakwater-docks/qa/r401-street-details-plan.json")


def run():
    t=get("R7_2_Traffic_and_Detail_Register.json")
    s=json.loads(Path("examples/breakwater_r74/road_batch/industrial_spans.json").read_text())["spans"]
    r=next(q for q in s if q["id"]=="R401SouthDual")
    seq=[q["chainage_m"] for q in t["centre_mark_candidates"] if q["road"]=="R401" and q["diagram"]=="1008"
         and r["start_m"]+1.25<=q["chainage_m"][0] and q["chainage_m"][1]<=r["end_m"]-1.25]
    assert seq==[[18,20],[24,26],[30,32]]
    z=next(q["stations_m_x_z_y"] for q in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if q["id"]=="R401")
    p=get("Breakwater_Docks_Masterplan_R7_1.json")
    guards={k:g for k,_,g in plan_shapes(p) if k!="R401"}
    for q in t["physical_crossing_candidates"]:
        for i,seg in enumerate(q["ends"]):
            guards[f'{q["id"]}:{i+1}']=line(seg).Buffer(6.,24)
    for q in t["junctions"]:
        guards[q["id"]]=point(q["point_xz"]).Buffer(8.,24)
    for q in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        guards["R74:"+q["id"]]=polygon(q["envelope_polygon_xz"])
        if len(q["access_link_xz"])>1:
            guards["R74-link:"+q["id"]]=line(q["access_link_xz"]).Buffer(.3,16)
    def check(a,b,u,v):
        ss=[a+(b-a)*i/40 for i in range(41)]
        footprint=polygon([point_on(z,s,u)[0] for s in ss]+[point_on(z,s,v)[0] for s in reversed(ss)])
        assert footprint.IsValid()
        near=sorted((footprint.Distance(g),k) for k,g in guards.items())
        assert near[0][0]>.4,near[:6]
        return {k:round(d,6) for d,k in near[:5]}
    return {"status":"R401_SOUTH_NATIVE_DRESSING_NO_ROUTE_OPENING","road":"R401","hard_span_m":[r["start_m"],r["end_m"]],
        "diagram":"1008","paint_width_m":.10,"exact_chains_m":seq,"excluded_cap_dashes_m":[[12,14],[36,38]],
        "paint_nearest_reserves_m":[check(*c,-.05,.05) for c in seq],
        "slab_and_kerb_cluster_nearest_m":check(21.1,29.1,3.691,5.555),"added_road_m":0,"roads_opened":0}
if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify",action="store_true")
    content=json.dumps(run(),indent=2)+"\n"
    if parser.parse_args().verify and TARGET.read_text()!=content:
        raise SystemExit("R401 plan differs")
    print(content,end="")
