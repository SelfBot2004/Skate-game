"""Check emitted E01 quay-join land take against survey and built reservations."""
import argparse
import json
from pathlib import Path
from e03_west_footprint import union
from east_link_reservations import guards
from next_road_spans import footprint_checks, get, rect


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("native", type=Path)
    cli.add_argument("baseline_footways", type=Path, help="e01_customs_baseline_cap_gate.gd footprint export")
    args = cli.parse_args()
    native = json.loads(args.native.read_text())
    built = json.loads(args.baseline_footways.read_text())["existing_footways"]
    assert set(built) == {"K304WestFootway", "K304MiddleFootway", "K304EastFootway", "B20ProtectedFootway"}
    assert len(native["new_joint"]) == 14 and len(native["outer_caps"]) == 2
    keep = guards("E01", get("R7_2_Traffic_and_Detail_Register.json"))
    for name, row in built.items():
        keep["built-footway:" + name] = union(row["cut"] + row["caps"])
    for name in ("K3-04", "W6-B20"):
        keep[name + "-future-sleeve"] = keep[name].Buffer(.25, 16)
    lamps = json.loads(Path("docs/breakwater-docks/qa/warehouse-wall-lights-native.json").read_text())
    for lamp in lamps["native"]["assets"]:
        keep["built-lamp:" + lamp["id"]] = rect(lamp["model_bounds"])
    entered = union(native["new_joint"])
    before = union(native["baseline_west"] + native["baseline_east"])
    after = union(native["trial_west"] + native["trial_east"])
    assert all(x.IsValid() and not x.IsEmpty() for x in (entered, before, after))
    # Recompiled exterior geometry may differ by minor raster subdivisions;
    # compare precise footprint areas and only tolerate negligible precision slivers.
    difference = after.Difference(before)
    pairs = footprint_checks(entered, [(k, v, v.GetEnvelope()) for k, v in keep.items()], 16.)
    closest, label = pairs[0]
    overlapping = {}
    worsened = {}
    for name, g in keep.items():
        if not g.Intersects(after):
            continue
        area0 = before.Intersection(g).GetArea()
        area1 = after.Intersection(g).GetArea()
        if area1 > .00001:
            overlapping[name] = [round(area0, 6), round(area1, 6)]
        if difference.Intersection(g).GetArea() > .00003:
            worsened[name] = round(difference.Intersection(g).GetArea(), 6)
    result = {
        "status": "CLOSED_NATIVE_LINK_ONLY",
        "hard_s_m": [151.25, 154.25],
        "new_formation_m2_in_gap": round(entered.GetArea(), 6),
        "nearest_guard": label,
        "minimum_gap_clearance_m": round(closest, 6),
        "nearest_clearances_m": {name: round(d, 6) for d, name in pairs[:12]},
        "existing_excluded_overlap_before_after_m2": overlapping,
        "added_reserve_encroachments_m2": worsened,
        "protected_footprint_count": len(keep),
        "passes": closest >= .40 and not worsened,
    }
    print(json.dumps(result, indent=2))
    return int(not result["passes"])


if __name__ == "__main__":
    raise SystemExit(main())
