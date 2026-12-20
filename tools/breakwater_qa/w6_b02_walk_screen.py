"""OGR screen of the W6-B02 straight interiors, including both hard and kerb widths."""
import argparse
import json
import math
from pathlib import Path

from footway_clearance_inventory import physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

OUT = Path("docs/breakwater-docks/qa/w6-b02-walk-screen.json")
MIN_CLEARANCE = .4


def run():
    path_id = "W6-B02"
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    path = next(r for r in plan["items"] if r["id"] == path_id)
    points = path["points"]
    assert path["width"] == 2 and path["status"] == "reserved_connection"
    assert points[1:22] == [[-253, z] for z in range(-70,-29,2)]
    assert points[21:] == [[-253-2*n, -30+2*n] for n in range(12)]
    lead = math.dist(*points[:2])
    assert abs(lead-1.2165086463351933) < 1e-10
    diag = math.sqrt(.5)
    specs = (
        ((-253.,-70.),(0.,1.),lead,9.25,27.25,40.),
        ((-253.,-30.),(-diag,diag),lead+40.,8.25,30.25,22.*math.sqrt(2.)),
    )
    common, _, land = reserve_geometry()
    common.update({key: row[2] for key, row in hold_shapes(traffic).items()})
    for r in plan["items"]:
        if r["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            g = physical(r)
            if g:
                common[r["id"]] = g
    del common[path_id]
    assert all(key in common for key in ("J12","PC48","N05"))
    guards = [(key, g, g.GetEnvelope()) for key, g in common.items()]
    out=[]
    for p,d,base,a,b,full_end in specs:
        def point(s,u):
            return [p[0]+s*d[0]-u*d[1],p[1]+s*d[1]+u*d[0]]
        def box(lo,hi):
            return [point(lo,-1.16),point(lo,1.16),point(hi,1.16),point(hi,-1.16)]
        poly = polygon(box(a,b))
        near=footprint_checks(poly,guards,9.)
        assert poly.IsValid() and land.Contains(poly) and near and near[0][0]>=MIN_CLEARANCE,near
        bad=footprint_checks(polygon(box(0.,full_end)),guards,MIN_CLEARANCE)
        assert bad,"Untrimmed leg should conflict with protected geometry"
        out.append({"limits_plan_chainage_m":[base+a,base+b], "walk_m":b-a,
                    "endpoint_xz":[point(a,0.),point(b,0.)],"footprint_points_xz":box(a,b),
                    "retained_clearances_m":{key:round(poly.Distance(common[key]),6) for key in ("J12","PC48","N05")},
                    "nearest":[{"id":k,"clearance_m":round(v,6)} for v,k in near[:8]],
                    "negative_untrimmed_blockers":[{"id":k,"clearance_m":round(v,6)} for v,k in bad]})
    assert sum(s["walk_m"] for s in out)==40.
    return {"status":"TWO_CLOSED_SECTION_INTERIORS_NOT_AN_ACCESS_OPENING","path_id":path_id,
            "walk_m":40.0,"clear_width_m":2.,"kerb_each_m":.16,
            "guarded_reservations":len(guards),"minimum_required_clearance_m":MIN_CLEARANCE,"spans":out}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args()
    evidence = json.dumps(run(),indent=2)+"\n"
    if args.verify and OUT.read_text()!=evidence:
        raise SystemExit("W6-B02 screen does not reproduce")
    print(evidence,end="")
