"""OGR screen of two original W3-02 strips, including both hard and kerb widths."""
import argparse
import json
from pathlib import Path

from footway_clearance_inventory import physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

OUT = Path("docs/breakwater-docks/qa/w302-walk-screen.json")
LIMITS = ((-183.0, -176.0), (-168.5, -157.5))
FULL = (-232.5, -152.5)
MIN_CLEARANCE = .40


def strip(a, b):
    return polygon([[a, 23.59], [a, 26.41], [b, 26.41], [b, 23.59]])


def run():
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    rows = {r["id"]: r for r in plan["items"]}
    path = rows["W3-02"]
    assert path["points"][2:4] == [[-232.5, 25], [-152.5, 25]] and path["width"] == 2.5
    mate = rows["K3-02"]
    assert "pedestrian-priority shared" in mate["circulation_class"]
    assert mate["status"] == "proposed"
    assert all(physical(mate).Contains(strip(a,b)) for a,b in LIMITS)
    common, _, land = reserve_geometry()
    common.update({k: v[2] for k, v in hold_shapes(traffic).items()})
    for r in plan["items"]:
        if r["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            g = physical(r)
            if g:
                common[r["id"]] = g
    # One route surface, not two. No other path or shared crossing is exempt.
    common.pop("W3-02")
    common.pop("K3-02")
    guards = [(key, g, g.GetEnvelope()) for key, g in common.items()]
    spans = []
    for a, b in LIMITS:
        cut = strip(a, b)
        near = footprint_checks(cut, guards, 5.)
        assert cut.IsValid() and land.Contains(cut) and near and near[0][0] >= MIN_CLEARANCE, near
        spans.append({"limits_world_x_m": [a,b], "metres": b-a,
                      "edge_polygon_xz": [[a,23.59],[a,26.41],[b,26.41],[b,23.59]],
                      "nearest": [{"id":key,"clearance_m":round(d,6)} for d,key in near[:12]]})
    bad = footprint_checks(strip(*FULL), guards, MIN_CLEARANCE)
    assert any(key == "K5-10" for _, key in bad) and any(key == "R74-link:T24" for _, key in bad)
    return {"path_id":"W3-02","world_z_m":25.,"shared_reservation":"K3-02",
            "status":"CLOSED_SCREENED_GEOMETRY_NOT_A_PEDESTRIAN_OR_SKATE_RELEASE",
            "native_target_m":sum(b-a for a,b in LIMITS),"walk_clear_width_m":path["width"],
            "kerb_each_m":.16,"guarded_reservations":len(guards),"minimum_clearance_m":MIN_CLEARANCE,
            "spans":spans,"rejected_untrimmed_blockers":[key for _,key in bad]}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args()
    evidence = json.dumps(run(), indent=2) + "\n"
    if args.verify and OUT.read_text() != evidence:
        raise SystemExit("W3-02 screen does not reproduce")
    print(evidence, end="")
