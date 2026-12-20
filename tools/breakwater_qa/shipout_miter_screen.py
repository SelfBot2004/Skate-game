"""Screen exact authored W306/W307 closed seam and fallback K3-24 footprint."""
import argparse
import json
import math
import re
from pathlib import Path

from footway_clearance_inventory import overlap, physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

QA = Path("docs/breakwater-docks/qa")
OUT = QA / "shipout-miter-screen.json"


def add(*points):
    return tuple(map(sum, zip(*points)))


def scale(k, v):
    return tuple(k * x for x in v)


def off(p, v, side):
    return add(p, scale(side, (-v[1], v[0])))


def strip(a, b, direction, w):
    return polygon([off(a, direction, -w), off(a, direction, w),
                    off(b, direction, w), off(b, direction, -w)])


def cap(c, d, w):
    return strip(add(c, scale(-.06, d)), add(c, scale(.06, d)), d, w)


def xy(p):
    return [round(v, 8) for v in p]


def build():
    approach = Path("examples/breakwater_r74")
    specs = []
    for path, pattern in zip(("w306", "w307"), (r"Z_END-\.22", r"Z_START\+\.22")):
        source = (approach / f"{path}_walk" / f"{path}_walk.gd").read_text()
        assert re.search(pattern, source) and "Vector3(2.82,1.14,.12)" in source
        assert "WALK_LIFT := .116" in source and "CROSS_SLOPE := .012" in source
        assert "WALK_HALF := 1.25" in source and "KERB_HALF := 1.41" in source
        vals = [re.search(rf"const {label}\s*:=[ ]*Vector2\(([^)]+)\)", source)[1]
                for label in ("BEGIN", "FORWARD")]
        begin, direction = [tuple(map(float, v.split(","))) for v in vals]
        nums = [float(re.search(rf"const {label}\s*:=[ ]*([.0-9]+)", source)[1])
                for label in ("Z_START", "Z_END")]
        bias = 132.5 if path == "w306" else 0.
        specs.append((begin, direction, [v-bias for v in nums]))
    (o1, d1, s1), (hub, d2, s2) = specs
    a = add(o1, scale(s1[1], d1))
    b = add(hub, scale(s2[0], d2))
    deck1 = strip(add(o1, scale(s1[0], d1)), a, d1, 1.41)
    deck2 = strip(b, add(hub, scale(s2[1], d2)), d2, 1.41)
    cap1 = add(a, scale(-.22, d1))
    cap2 = add(b, scale(.22, d2))
    nsum = add((-d1[1], d1[0]), (-d2[1], d2[0]))
    m = scale(1.41 / sum(i*j for i, j in zip(nsum, (-d1[1], d1[0]))), nsum)
    footprint = polygon([off(a, d1, -1.41), add(hub, scale(-1, m)), off(b, d2, -1.41),
                         off(b, d2, 1.41), add(hub, m), off(a, d1, 1.41)])
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    common, _, land = reserve_geometry()
    common.update({k: row[2] for k, row in hold_shapes(traffic).items()})
    for row in plan["items"]:
        if row["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            if (shape := physical(row)) is not None:
                common[row["id"]] = shape
    guards = [(k, v, v.GetEnvelope()) for k, v in common.items() if k not in ("W3-06", "W3-07")]
    closest = footprint_checks(footprint, guards, 10)
    assert footprint.IsValid() and land.Contains(footprint) and closest[0][0] >= .4
    assert overlap(footprint, deck1) < 1e-7 and overlap(footprint, deck2) < 1e-7
    assert all(footprint.Distance(cap(p, d, 1.41)) > .15 for p, d in ((cap1, d1), (cap2, d2)))
    ledger = json.loads((QA / "footway-pass-summary.json").read_text())
    existing = {key for row in ledger["credited_fixtures"] for key in row["path_ids"]}
    assert {"W3-06", "W3-07"} <= existing and "K3-24" not in existing
    k = next(row for row in plan["items"] if row["id"] == "K3-24")
    pts = k["points"]
    lo, hi = 26.50, 38.25
    start = math.dist(pts[0], pts[1]) + math.dist(pts[1], pts[2])
    heading = scale(1/math.dist(pts[2], pts[3]), add(pts[3], scale(-1, pts[2])))
    x, z = [add(pts[2], scale(s-start, heading)) for s in (lo, hi)]
    alt = strip(x, z, heading, k["width"]*.5 + .16)
    fallback = footprint_checks(alt, [(key, shape, shape.GetEnvelope())
        for key, shape in common.items() if key != "K3-24"], 35)
    assert land.Contains(alt) and fallback[0][0] >= .4
    return dict(
        status="TRAPPED_NATIVE_REVIEW_NO_CREDIT_NO_ROAD_OR_PATH_RELEASE",
        join_centres_xz=[xy(p) for p in (a, hub, b)],
        length_along_axes_m=round(math.dist(a, hub)+math.dist(hub, b), 8),
        chord_m=round(math.dist(a,b), 8),
        yaw_change_deg=round(math.degrees(math.acos(sum(x*y for x,y in zip(d1,d2)))), 8),
        clear_width_m=2.5, kerb_each_side_m=.16,
        footprint_m2=round(footprint.GetArea(), 8),
        footprint_xz=[xy(p) for p in footprint.GetGeometryRef(0).GetPoints()],
        prior_deck_overlaps_m2=[round(overlap(footprint, v), 8) for v in (deck1, deck2)],
        internal_caps_centres_xz=[xy(p) for p in (cap1, cap2)],
        internal_cap_size_m=[2.82,1.14,.12],
        both_cap_gap_to_infill_m=[round(footprint.Distance(cap(p,d,1.41)), 8)
                                  for p,d in ((cap1,d1),(cap2,d2))],
        unchanged_cross_slope_percent=1.2,
        protections_m={id:round(footprint.Distance(common[id]), 8)
            for id in ("K3-24","K3-25","K3-26","PC26","PC27","PC30","PC31","LB19")},
        alternate=dict(id="K3-24", phase="plan_only_uncredited", plan_chainage_m=[lo,hi],
            centreline_m=hi-lo, clear_width_m=k["width"], footprint_m2=round(alt.GetArea(), 8),
            exact_guard_size_m=[3.82,1.14,.12], guard_stations_m=[lo+.22,hi-.22],
            guard_centres_xz=[xy(add(x,scale(.22,heading))),xy(add(z,scale(-.22,heading)))],
            nearest_keepouts_m={key:round(distance,8) for distance,key in fallback[:8]},
            pc26_clearance_m=round(alt.Distance(common["PC26"]),8)),
    )


if __name__ == "__main__":
    arg = argparse.ArgumentParser(description=__doc__)
    arg.add_argument("--verify",action="store_true")
    args = arg.parse_args()
    content = json.dumps(build(),indent=2)+"\n"
    if args.verify and OUT.read_text()!=content:
        raise SystemExit("Ship Out miter plan evidence changed")
    print(content,end="")
