"""OGR screen of the W6-B01 straight interiors, including both hard and kerb widths."""
import argparse
import json
import math
from pathlib import Path

from footway_clearance_inventory import physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

OUT = Path("docs/breakwater-docks/qa/w6-b01-walk-screen.json")
MIN_CLEARANCE = .4


def run():
    path_id = "W6-B01"
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    path = next(r for r in plan["items"] if r["id"] == path_id)
    points = path["points"]
    assert path["width"]==2. and path["status"]=="reserved_connection"
    assert points[4:21]==[[-327,z] for z in range(-80,-47,2)]
    from_path_start = sum(math.dist(a,b) for a,b in zip(points[:4],points[1:5]))
    specs = ((10.25,18.5),(21.5,29.5))
    common, _, land = reserve_geometry()
    common.update({key: row[2] for key, row in hold_shapes(traffic).items()})
    for r in plan["items"]:
        if r["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            g = physical(r)
            if g:
                common[r["id"]] = g
    del common[path_id]
    assert all(key in common for key in ("J01","PC38","ACC-B01","W6-GATE"))
    guards = [(key, g, g.GetEnvelope()) for key, g in common.items()]
    out=[]
    for a,b in specs:
        def point(s,u):
            return [-327.+u,-80.+s]
        def box(lo,hi):
            return [point(lo,-1.16),point(lo,1.16),point(hi,1.16),point(hi,-1.16)]
        poly = polygon(box(a,b))
        near=footprint_checks(poly,guards,9.)
        assert poly.IsValid() and land.Contains(poly) and near and near[0][0]>=MIN_CLEARANCE,near
        bad=footprint_checks(polygon(box(0.,32.)),guards,MIN_CLEARANCE)
        assert bad,"Untrimmed leg should conflict with protected geometry"
        out.append({"limits_world_z_m":[-80.+a,-80.+b],
                    "limits_plan_chainage_m":[from_path_start+a,from_path_start+b], "walk_m":b-a,
                    "endpoint_xz":[point(a,0.),point(b,0.)],"footprint_points_xz":box(a,b),
                    "retained_clearances_m":{key:round(poly.Distance(common[key]),6) for key in ("J01","PC38","ACC-B01","W6-GATE")},
                    "nearest":[{"id":k,"clearance_m":round(v,6)} for v,k in near[:8]],
                    "negative_untrimmed_blockers":[{"id":k,"clearance_m":round(v,6)} for v,k in bad]})
    assert sum(s["walk_m"] for s in out)==16.25
    return {"status":"TWO_CLOSED_SECTION_INTERIORS_NOT_AN_ACCESS_OPENING","path_id":path_id,
            "walk_m":16.25,"clear_width_m":2.,"kerb_each_m":.16,
            "guarded_reservations":len(guards),"minimum_required_clearance_m":MIN_CLEARANCE,"spans":out}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args()
    evidence = json.dumps(run(),indent=2)+"\n"
    if args.verify and OUT.read_text()!=evidence:
        raise SystemExit("W6-B01 screen does not reproduce")
    print(evidence,end="")
