"""N01 north details: verify complete mark candidates and preserve closed reserves."""
import argparse
import json
from pathlib import Path
from j22_shared_approach import get, point_on, plan_shapes
from next_road_spans import point, line, polygon

SOURCE=Path("examples/breakwater_r74/n01_north_details/placements.json")
OUT=Path("docs/breakwater-docks/qa/n01-north-details-plan.json")


def run():
    d=json.loads(SOURCE.read_text())
    t=get("R7_2_Traffic_and_Detail_Register.json")
    align=next(r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if r["id"]=="N01")
    guards={k:g for k,_,g in plan_shapes(get("Breakwater_Docks_Masterplan_R7_1.json")) if k!="N01"}
    for j in t["junctions"]:
        guards[j["id"]]=point(j["point_xz"]).Buffer(8.,24)
    for c in t["physical_crossing_candidates"]:
        for i,row in enumerate(c["ends"]):
            guards[f'{c["id"]}:{i+1}']=line(row).Buffer(6.,24)
    for q in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        guards["R74:"+q["id"]]=polygon(q["envelope_polygon_xz"])
        if len(q["access_link_xz"])>1:
            guards["R74-link:"+q["id"]]=line(q["access_link_xz"]).Buffer(.3,16)
    hi=d["hard_m"][1]-1.25
    lo=d["hard_m"][0]+1.25
    marks=[r["chainage_m"] for r in t["centre_mark_candidates"] if r["road"]=="N01" and r["diagram"]=="1008" and r["width_m"]==.1
           and r["chainage_m"][0]>=lo and r["chainage_m"][1]<=hi]
    assert marks==d["marks_m"] and len(marks)==3
    def footprint(a,b,u,v):
        assert lo<=a<b<=hi and -3.605<=u<v<=3.605
        sa=[a+(b-a)*i/30 for i in range(31)]
        ring=polygon([point_on(align,s,u)[0] for s in sa]+[point_on(align,s,v)[0] for s in reversed(sa)])
        assert ring.IsValid()
        nearby=sorted((ring.Distance(g),k) for k,g in guards.items())
        assert nearby[0][0]>=.4
        return {"chainage_m":[round(a,5),round(b,5)],"cross_m":[round(u,5),round(v,5)],
                "nearest_survey_reserves_m":{k:round(n,6) for n,k in nearby[:8]}}
    return {"status":"HELD_NATIVE_N01_DRESSING_NO_TRAFFIC_OR_HYDRAULICS","inherited_chainage_m":d["hard_m"],
            "r72_mark_width_m":.10,"excluded_near_cap_m":[[168.615,170.615]],
            "marks":[footprint(a,b,-.05,.05) for a,b in marks],
            "hardware":[dict(id=r["id"],**footprint(r["s"]-r["half_s"],r["s"]+r["half_s"],r["u"]-r["half_u"],r["u"]+r["half_u"])) for r in d["details"]],
            "added_road_m":0.0,"opened_routes":0}
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    text=json.dumps(run(),indent=2)+"\n"
    if p.parse_args().verify and text!=OUT.read_text():
        raise SystemExit("N01 North report differs")
    print(text,end="")
