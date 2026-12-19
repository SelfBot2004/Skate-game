"""W6-B14 independent footway; keep PC49 and road formations untouched."""
import argparse
import json
import math
from pathlib import Path
from next_road_spans import ADVISORY, CLEAR, footprint_checks, get, line, site, polygon
from n08_gap_screen import authored_at, station_grid, shift, strip

OUTPUT=Path("docs/breakwater-docks/qa/w6-b14-pavement-screen.json")

def axis(z):
    t=max(0.,min(1.,(z-246.5)/5.))
    return -145.+2.*t**3*(10.+t*(-15.+6.*t)),z

def build():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    survey=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    source=next(r for r in plan["items"] if r["id"]=="W6-B14")
    assert source["width"]==2. and source["status"]=="reserved_connection"
    guards={}
    for r in plan["items"]:
        if r["id"]=="W6-B14" or r["layer"] in ADVISORY:continue
        g=site(r)
        if g is not None and not g.IsEmpty():guards[r["id"]]=g if g.IsValid() else g.MakeValid()
    for rec in overlay["ground_stunt_assembly_register"]:
        guards["R74:"+rec["id"]]=polygon(rec["envelope_polygon_xz"])
        if len(rec["access_link_xz"])>1:guards["Access:"+rec["id"]]=line(rec["access_link_xz"]).Buffer(.30,16)
    for rec in traffic["physical_crossing_candidates"]:
        for i,ends in enumerate(rec["ends"]):
            guards[f'{rec["id"]}:{i+1}']=line(ends).Buffer(6. if rec["id"]=="PC49" else .50,24)
    p=next(r["stations_m_x_z_y"] for r in survey["road_profiles"] if r["id"]=="N08")
    base=lambda s:authored_at(p,s)[0]
    def n08(s):
        t=max(0.,min(1.,(s-104.)/15.))
        return shift(base,s,-.74*t**3*(10.+t*(-15.+6.*t)))
    guards["N08NativeContinuousFormation"]=strip(n08,station_grid(92.25,152.75,.075),-6.11,4.33)
    items=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    stations=station_grid(236.5,253.,.05)
    deck=strip(axis,stations,-1.16,1.16)
    distances=footprint_checks(deck,items,6.)
    assert distances[0][0]>=CLEAR and polygon(plan["land_polygon"]).Contains(deck)
    theoretical=strip(axis,station_grid(229.5,253.,.05),-1.16,1.16)
    assert theoretical.Intersects(guards["PC49:1"])
    route=line(source["points"])
    route_delta=max(route.Distance(line([axis(z),axis(z+.00001)])) for z in stations)
    positions=[axis(z) for z in stations]
    length=sum(math.dist(a,b) for a,b in zip(positions,positions[1:]))
    return dict(status="LOCAL_NATIVE_PAVEMENT_CANDIDATE_PC49_HELD",plan_id="W6-B14",
        z_limits_m=[236.5,253.0],walk_clear_width_m=2.0,modelled_kerb_each_m=.16,
        alignment_arc_m=round(length,6),max_axis_delta_from_plan_m=round(route_delta,6),
        grade_limit_percent=5.,crossfall_percent=1.2,screened_features=len(items),
        plan_distances_m={k:round(v,6) for v,k in distances},
        negative_control="Untrimmed extension to z229.5 intersects the unchanged PC49 ribbon")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    result=json.dumps(build(),indent=2)+"\n"
    if a.verify and OUTPUT.read_text()!=result:raise SystemExit("W6-B14 plan evidence differs")
    print(result,end="")
