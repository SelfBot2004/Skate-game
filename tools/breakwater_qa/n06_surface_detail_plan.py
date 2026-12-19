"""Proof that N06 paint and asphalt infills fit the already surveyed compact carriageway."""
import argparse
import json
from pathlib import Path
from j22_shared_approach import get, point_on, plan_shapes
from next_road_spans import line, point, polygon

OUT=Path("docs/breakwater-docks/qa/n06-surface-details-plan.json")
BASE=Path("examples/breakwater_r74/n06_surface_detail/placements.json")


def run():
    data=json.loads(BASE.read_text())
    t=get("R7_2_Traffic_and_Detail_Register.json")
    p=get("Breakwater_Docks_Masterplan_R7_1.json")
    z=next(q["stations_m_x_z_y"] for q in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if q["id"]=="N06")
    rows={r["id"]:[r["start_m"],r["end_m"]] for r in json.loads(Path("examples/breakwater_r74/n06_reprofile/n06_reprofile.json").read_text())["spans"]}
    guards={k:g for k,_,g in plan_shapes(p) if k!="N06"}
    for q in t["physical_crossing_candidates"]:
        for i,seg in enumerate(q["ends"]):
            guards[f'{q["id"]}:{i+1}']=line(seg).Buffer(6.,24)
    for q in t["junctions"]:
        guards[q["id"]]=point(q["point_xz"]).Buffer(8.,24)
    for q in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        guards["R74:"+q["id"]]=polygon(q["envelope_polygon_xz"])
        if len(q["access_link_xz"])>1:
            guards["R74-link:"+q["id"]]=line(q["access_link_xz"]).Buffer(.3,16)
    def proof(row,a,b,u,w):
        assert a>=rows[row][0]+1.25 and b<=rows[row][1]-1.25 and max(abs(u),abs(w))<3.47
        ss=[a+i*(b-a)/40 for i in range(41)]
        bias=data["profile_offset_m"]
        g=polygon([point_on(z,s,u+bias)[0] for s in ss]+[point_on(z,s,w+bias)[0] for s in reversed(ss)])
        assert g.IsValid()
        near=sorted((g.Distance(h),k) for k,h in guards.items())
        assert near[0][0]>.40, near[:6]
        return {"span":row,"bounds":[round(v,5) for v in [a,b,u,w]],"nearest_m":{k:round(d,6) for d,k in near[:8]}}
    marks=[]
    for m in data["marks"]:
        assert any(q["road"]=="N06" and q["diagram"]=="1008" and q["chainage_m"]==[m["start"],m["end"]] and q["width_m"]==.1 for q in t["centre_mark_candidates"])
        marks.append(proof(m["span"],m["start"],m["end"],-.05,.05))
    patches=[dict(ident=f["id"],**proof(f["span"],f["s"]-f["ds"],f["s"]+f["ds"],f["u"]-f["du"],f["u"]+f["du"])) for f in data["repairs"]]
    return {"status":"N06_COMPACT_REPROFILES_SURFACE_ONLY","profile_offset_m":data["profile_offset_m"],
            "marks":marks,"repairs":patches,"new_road_m":0,"opened_roads":0}
if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--verify",action="store_true")
    txt=json.dumps(run(),indent=2)+"\n"
    if cli.parse_args().verify and txt!=OUT.read_text():
        raise SystemExit("N06 closure proof differs")
    print(txt,end="")
