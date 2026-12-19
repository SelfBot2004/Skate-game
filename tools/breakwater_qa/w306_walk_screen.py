"""Screen the exact final-leg W3-06 offset strip; no road/PC holds may open."""
import argparse
import json
import math
from pathlib import Path
from footway_clearance_inventory import physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

OUT=Path("docs/breakwater-docks/qa/w306-walk-screen.json")
def build():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    candidate=next(r for r in plan["items"] if r["id"]=="W3-06")
    p,q=candidate["points"][1:]
    assert p==[-57.5,290] and q==[-50,305] and candidate["width"]==2.5
    dx,dz=(q[0]-p[0])/math.dist(p,q),(q[1]-p[1])/math.dist(p,q)
    def point(s,u):
        return [p[0]+s*dx-u*dz,p[1]+s*dz+u*dx]
    def strip(a,b):
        return polygon([point(a,-1.41),point(a,1.41),point(b,1.41),point(b,-1.41)])
    cut=strip(8.,14.75)
    common,_,land=reserve_geometry()
    common.update({k:v[2] for k,v in hold_shapes(traffic).items()})
    for row in plan["items"]:
        if row["layer"] in ("paths","roads","skate_routes","parking_access"):
            g=physical(row)
            if g:common[row["id"]]=g
    common.pop("W3-06")
    guards=[(k,g,g.GetEnvelope()) for k,g in common.items()]
    near=footprint_checks(cut,guards,8.)
    assert cut.IsValid() and land.Contains(cut) and near and near[0][0]>=.4,near
    assert 14.75 < math.dist(p,q)
    neg=footprint_checks(strip(0.,math.dist(p,q)),guards,.4)
    assert neg,"untrimmed full leg expected to conflict with surveyed controls"
    return dict(status="NOMINAL_CAD_CLOSED_APPROACH",path_id="W3-06",axis="plan_chainage",limits_m=[140.5,147.25],native_target_m=6.75,walk_clear_width_m=2.5,
                concrete_kerb_each_side_m=.16,footprint_area_m2=round(cut.GetArea(),6),footprint_points=[point(8.,-1.41),point(8.,1.41),point(14.75,1.41),point(14.75,-1.41)],
                tested_reserves=len(guards),retained_crossing_clearances_m={
                    k:round(cut.Distance(common[k]),6) for k in ("PC26","PC30","W3-07")},nearest=[dict(id=i,clearance_m=round(d,6)) for d,i in near[:12]],
                negative_full_leg_interferences=[dict(id=i,clearance_m=round(d,6)) for d,i in neg])
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    data=json.dumps(build(),indent=2)+chr(10)
    if a.verify and OUT.read_text()!=data:raise SystemExit("W3-06 plan evidence differs")
    print(data,end="")
