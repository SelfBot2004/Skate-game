"""Compare K3-24 preview geometry with the survey and protected footprints."""
import json
import math
import re
from pathlib import Path

from footway_clearance_inventory import physical
from junction_crossing_dependencies import geometry as hold_shapes
from next_road_spans import footprint_checks, get
from road_followup_audit import reserve_geometry
from shipout_miter_screen import add, cap, scale, strip, xy


def build():
    source = Path("examples/breakwater_r74/k324_walk/k324_walk.gd").read_text()
    lo, hi, inset = (float(re.search(rf"const {name} := ([.\d]+)", source)[1])
                     for name in ("X_MIN", "X_MAX", "CAP_INSET"))
    origin, direction = (tuple(map(float, re.search(rf"const {n} := Vector2\(([^)]+)\)", source)[1].split(",")))
                         for n in ("ORIGIN", "HEADING"))
    half = float(re.search(r"func walk_half_width\(\) -> float: return ([.\d]+)", source)[1])
    assert "Vector3(.12,1.14,3.82)" in source and abs(math.hypot(*direction)-1) < 1e-9
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    own = next(row for row in plan["items"] if row["id"] == "K3-24")
    first, second, pivot, end = own["points"][:4]
    length = math.dist(pivot, end)
    previous = math.dist(first, second)+math.dist(second, pivot)
    expected = tuple((b-a)/length for a, b in zip(pivot, end))
    assert previous < lo < hi < previous+length and half*2 == own["width"]
    assert math.dist(expected, direction) < 1e-8
    assert math.dist(origin, add(pivot,scale(lo-previous, expected))) < 1e-7
    far = add(origin, scale(hi-lo, direction))
    deck = strip(origin, far, direction, half+.16)
    caps = [cap(add(origin, scale(s-lo, direction)), direction, half+.16) for s in (lo+inset, hi-inset)]
    common, _, land = reserve_geometry()
    common.update({k: row[2] for k, row in hold_shapes(traffic).items()})
    for item in plan["items"]:
        if item["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            if (shape := physical(item)) is not None:
                common[item["id"]] = shape
    del common[own["id"]]
    guards = [(key, shape, shape.GetEnvelope()) for key, shape in common.items()]
    closest = footprint_checks(deck, guards, 10)
    assert deck.IsValid() and land.Contains(deck) and closest[0][0] >= .4
    assert all(deck.Buffer(1e-8).Contains(panel) for panel in caps)
    return dict(id=own["id"], plan_chainage_m=[lo,hi], centreline_m=hi-lo, clear_width_m=2*half,
                footprint_m2=round(deck.GetArea(),8), end_points_xz=[xy(origin),xy(far)],
                protected_footprints=len(guards), nearest_keepouts_m={k:round(d,8) for d,k in closest},
                pc26_clearance_m=round(deck.Distance(common["PC26"]),8),
                cap_size_m=[3.82,1.14,.12], cap_stations_m=[lo+inset,hi-inset])


if __name__ == "__main__":
    print(json.dumps(build(),indent=2,ensure_ascii=False))
