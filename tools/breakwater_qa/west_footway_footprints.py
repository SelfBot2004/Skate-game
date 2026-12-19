"""Verify W402/W404 exact native cut and barrier footprints against kept reserves."""
import argparse
import json
from pathlib import Path
from e03_west_footprint import union
from next_road_spans import ADVISORY,CLEAR,footprint_checks,geometry,get,line,point,polygon,site

WINDOWS={
    "W402LowerFootway":("W402",10.,20.75),
    "W402MiddleFootway":("W402",29.,63.75),
    "W404EastArmFootway":("W404",112.,150.75),
    "W404WestArmFootway":("W404",159.,186.),
}
REPORT=Path("docs/breakwater-docks/qa/west-footway-clearance.json")

def reserves():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    profile={x["id"]:x["stations_m_x_z_y"] for x in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profile.update({x["id"]:x["stations_m_x_z_y"] for x in overlay["terrain_profile_overrides"]})
    shapes={}
    for item in plan["items"]:
        if item["layer"] in ADVISORY:continue
        g=site(item)
        if g is not None and not g.IsEmpty():shapes[item["id"]]=g if g.IsValid() else g.MakeValid()
    for rec in traffic["junctions"]:shapes[rec["id"]]=point(rec["point_xz"]).Buffer(8.,24)
    for rec in traffic["physical_crossing_candidates"]:
        for i,ends in enumerate(rec["ends"]):
            shapes[f'{rec["id"]}:{i+1}']=line(ends).Buffer(6.,24)
    for rec in overlay["ground_stunt_assembly_register"]:
        shapes["native-plan-"+rec["id"]]=polygon(rec["envelope_polygon_xz"])
        if len(rec["access_link_xz"])>1:shapes[rec["id"]+"-access"]=line(rec["access_link_xz"]).Buffer(.30,16)
    widths={x["road"]:x["width_m"]*.5 for x in traffic["roads"]}
    for file in sorted(Path("examples/breakwater_r74").glob("road_batch*/*.json")):
        for row in json.loads(file.read_text()).get("spans",[]):
            w=widths[row["road"]]
            plus=2.61 if row["section"] in ("left","dual") else .83
            minus=2.61 if row["section"] in ("right","dual") else .83
            g=geometry(profile[row["road"]],row["start_m"]-1.25,row["end_m"]+1.25,w+plus,w+minus,.1)
            if g is not None:shapes["BatchFormation:"+row["id"]]=g
    # Do not mistake the planned road centerline width for exact road clearance.
    # The current baseline includes R401/W402 asymmetric road-pavement variants;
    # test keeps all first-hit native R401 carriageways and exact macro borders,
    # and adds conservative positive clearance checks on the shared baseline.
    return shapes

def exact(witness):
    assert set(witness["walk"])==set(WINDOWS)
    base=reserves()
    for key in ("exact_prior_road_cuts","exact_prior_road_caps"):
        assert witness.get(key), key
        base[key]=union(witness[key])
    witness=witness["walk"]
    rows={}
    for id, (own,a,b) in WINDOWS.items():
        item=witness[id]
        assert len(item["caps"])==2 and item["cut"], id
        forms={"cut":union(item["cut"]),"caps":union(item["caps"])}
        guards=dict(base)
        guards.pop(own)
        for other,piece in witness.items():
            if other!=id and other in WINDOWS:
                guards["OtherFootway:"+other]=union(piece["cut"]+piece["caps"])
        nearest={}
        area={}
        for name,g in forms.items():
            assert not g.IsEmpty() and g.IsValid(), (id,name)
            distances=footprint_checks(g,[(k,p,p.GetEnvelope()) for k,p in guards.items()],5.)
            assert distances and distances[0][0]>=CLEAR,(id,name,distances[:6])
            nearest[name]={k:round(v,6) for v,k in distances[:7]}
            area[name]=round(g.GetArea(),6)
        rows[id]=dict(route=own,hard_s_m=[a,b],walk_hard_m=b-a,clear_width_m=2.5,
                      occupied_m2=area,nearest_m=nearest,guard_count=len(guards))
    return dict(status="CLOSED_NATIVE_WEST_FOOTWAYS",walk_hard_m=sum(r["walk_hard_m"] for r in rows.values()),
                junction_buffer_m=8.,crossing_buffer_m=6.,minimum_clearance_m=CLEAR,spans=rows)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("exact_footprints",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    result=json.dumps(exact(json.loads(a.exact_footprints.read_text())),indent=2)+"\n"
    if a.verify and result!=REPORT.read_text():raise SystemExit("West exact footprints differ")
    print(result,end="")
