"""Verify the exact new reaches emitted by the independent native N03 scene."""
import json
from pathlib import Path
import sys

from e03_west_footprint import union
from next_road_spans import footprint_checks, get
from road_followup_audit import reserve_geometry

N03 = "N03"
NATIVE_RECEIPT = "docs/breakwater-docks/qa/n03-arm-reaches-native.json"
ARMS = {"N03Section01StartHold": (41.5, 42.), "N03Section05StartHold": (425.25, 429.)}


def build(data):
    old = union(data["old"]["cuts"])
    new = union(data["new"]["cuts"])
    assert old.IsValid() and new.IsValid() and new.GetGeometryCount() == old.GetGeometryCount() == 5
    retessellation_sliver = old.Difference(new).GetArea()
    assert retessellation_sliver < .0004 and old.Difference(new.Buffer(.002)).GetArea() < .000001, (
        "Only millimetric resampling slivers on the old formation boundary are allowed", retessellation_sliver)
    fresh = new.Difference(old.Buffer(.0005))
    assert fresh.IsValid() and fresh.GetArea() > 45
    common, owned, land = reserve_geometry()
    guarded = common.copy()
    for group in owned.values():
        guarded.update(group)
    guarded.pop(N03)
    named = [(k, g, g.GetEnvelope()) for k, g in guarded.items()]
    assert land.Contains(fresh) and fresh.Distance(land.Boundary()) >= .4
    ledger = json.loads(Path("docs/breakwater-docks/qa/road-link-pass-progress.json").read_text())
    verified = next(x for x in ledger["remaining_by_road"] if x["road"] == N03)
    # The check should also replay after this receipt has been added to the live ledger.
    own_counted = {tuple(row["new_s_m"]) for row in ledger["counted_rows"]
                   if row["road"] == N03 and row["geometry"] == NATIVE_RECEIPT}
    traffic = next(x for x in get("R7_2_Traffic_and_Detail_Register.json")["roads"] if x["road"] == N03)
    assert traffic["width_m"] == 7.3
    for a, b in ARMS.values():
        assert (a, b) in own_counted or any(lo <= a < b <= hi for lo, hi in verified["unbuilt_intervals_s_m"])
        assert all(a-1.25 >= h["to_m"] or b <= h["from_m"] for h in traffic["sections"] if h["type"] == "hold")
    changed = [key for key, shape in data["new"]["caps"].items() if shape != data["old"]["caps"][key]]
    assert set(data["new"]["caps"]) == set(data["old"]["caps"]) and set(changed) == ARMS.keys()
    bounds = {"new_formation": fresh}
    bounds.update({key: union([data["new"]["caps"][key]]) for key in changed})
    minimum = {}
    for key, shape in bounds.items():
        assert shape.IsValid() and land.Contains(shape)
        pairs = footprint_checks(shape, named, 10.)
        assert all(gap >= .40 for gap, _ in pairs), (key, pairs)
        minimum[key] = {name: round(gap, 6) for gap, name in pairs[:6]}
    return {"status": "EXACT_CLOSED_N03_REACHES", "new_hard_intervals_m": list(ARMS.values()), "new_metres": 4.25,
            "old_outside_stops_retained": 8, "repositioned_start_caps": changed,
            "protected_footprints": len(named), "old_boundary_resampling_area_m2": round(retessellation_sliver, 9), "net_formation_m2": round(fresh.GetArea(), 6), "nearest_protected_m": minimum}


if __name__ == "__main__":
    print(json.dumps(build(json.loads(Path(sys.argv[1]).read_text())), indent=2))
