"""OGR screen of the W3-01 gate-to-campus interiors, including both hard and kerb widths."""
import argparse
import json
import math
from pathlib import Path

from footway_clearance_inventory import physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

OUT = Path("docs/breakwater-docks/qa/w301-walk-screen.json")
MIN_CLEARANCE = .4


def run():
    path_id = "W3-01"
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    path = next(r for r in plan["items"] if r["id"] == path_id)
    points = path["points"]
    assert path["width"]==2.5 and path["status"]=="proposed"
    assert points==[[-305,-35],[-305,-27.5],[-277.5,0],[-260,0],[-257.5,2.5],[-245,30]]
    diag = math.sqrt(.5)
    east_base = 7.5+math.dist(*points[1:3])
    specs = (
        (points[1],(diag,diag),7.5,20.25,35.5,math.dist(*points[1:3])),
        (points[2],(1.,0.),east_base,.25,4.75,17.5),
    )
    common, _, land = reserve_geometry()
    common.update({key: row[2] for key, row in hold_shapes(traffic).items()})
    for r in plan["items"]:
        if r["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            g = physical(r)
            if g:
                common[r["id"]] = g
    del common[path_id]
    assert all(key in common for key in ("K3-01","PC01","PC28","N05"))
    guards = [(key, g, g.GetEnvelope()) for key, g in common.items()]
    out=[]
    for p,d,base,a,b,full_end in specs:
        def point(s,u):
            return [p[0]+s*d[0]-u*d[1],p[1]+s*d[1]+u*d[0]]
        def box(lo,hi):
            return [point(lo,-1.41),point(lo,1.41),point(hi,1.41),point(hi,-1.41)]
        poly = polygon(box(a,b))
        near=footprint_checks(poly,guards,9.)
        assert poly.IsValid() and land.Contains(poly) and near and near[0][0]>=MIN_CLEARANCE,near
        bad=footprint_checks(polygon(box(0.,full_end)),guards,MIN_CLEARANCE)
        assert bad,"Untrimmed leg should conflict with protected geometry"
        out.append({"limits_plan_chainage_m":[base+a,base+b], "walk_m":b-a,
                    "endpoint_xz":[point(a,0.),point(b,0.)],"footprint_points_xz":box(a,b),
                    "retained_clearances_m":{key:round(poly.Distance(common[key]),6) for key in ("K3-01","PC01","PC28","N05")},
                    "nearest":[{"id":k,"clearance_m":round(v,6)} for v,k in near[:8]],
                    "negative_untrimmed_blockers":[{"id":k,"clearance_m":round(v,6)} for v,k in bad]})
    assert sum(s["walk_m"] for s in out)==19.75
    return {"status":"TWO_CLOSED_SECTION_INTERIORS_NOT_AN_ACCESS_OPENING","path_id":path_id,
            "walk_m":19.75,"clear_width_m":2.5,"kerb_each_m":.16,
            "guarded_reservations":len(guards),"minimum_required_clearance_m":MIN_CLEARANCE,"spans":out}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args()
    evidence = json.dumps(run(),indent=2)+"\n"
    if args.verify and OUT.read_text()!=evidence:
        raise SystemExit("W3-01 screen does not reproduce")
    print(evidence,end="")
