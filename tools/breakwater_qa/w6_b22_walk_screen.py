"""OGR screen of the W6-B22 straight strip, including both hard and kerb widths."""
import argparse
import json
from pathlib import Path

from footway_clearance_inventory import physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

OUT = Path("docs/breakwater-docks/qa/w6-b22-walk-screen.json")
LIMITS = (52.5, 81.)
MIN_CLEARANCE = .4


def strip(a, b):
    return polygon([[a, -3.16], [a, -.84], [b, -.84], [b, -3.16]])


def run():
    path_id = "W6-B22"
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    path = next(r for r in plan["items"] if r["id"] == path_id)
    assert path["points"][8:] == [[i, -2] for i in range(51, 90, 2)]
    assert path["width"] == 2 and path["status"] == "reserved_connection"
    common, _, land = reserve_geometry()
    common.update({key: row[2] for key, row in hold_shapes(traffic).items()})
    for r in plan["items"]:
        if r["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            g = physical(r)
            if g:
                common[r["id"]] = g
    del common[path_id]
    assert "J17" in common
    guards = [(key, g, g.GetEnvelope()) for key, g in common.items()]
    kept = strip(*LIMITS)
    near=footprint_checks(kept, guards, 9.)
    assert kept.IsValid() and land.Contains(kept) and near and near[0][0] >= MIN_CLEARANCE, near
    bad = footprint_checks(strip(51,89), guards, MIN_CLEARANCE)
    assert bad, "Untrimmed J17-facing approach should remain uncredited"
    return {"status":"CAPPED_STRAIGHT_FOOTWAY_NO_OPENING","path_id":path_id,
            "world_z_m":-2., "limits_world_x_m":list(LIMITS), "length_m":LIMITS[1]-LIMITS[0],
            "clear_width_m":2.,"kerb_each_m":.16,
            "footprint_area_m2":round(kept.GetArea(),6),"guarded_reservations":len(guards),
            "minimum_j17_distance_m":round(kept.Distance(common["J17"]),6),
            "nearest":[{"id":key,"clearance_m":round(d,6)} for d,key in near[:12]],
            "rejected_untrimmed_blockers":[{"id":key,"clearance_m":round(d,6)} for d,key in bad]}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args()
    evidence = json.dumps(run(),indent=2)+"\n"
    if args.verify and OUT.read_text()!=evidence:
        raise SystemExit("W6-B22 screen does not reproduce")
    print(evidence,end="")
