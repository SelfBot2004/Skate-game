"""Check the N03 early joined arm from actual native cut polygons and panels."""
import json
import sys
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import footprint_checks, get
from road_followup_audit import reserve_geometry

NEW = (39., 41.5)
FIRST = "N03Section01StartHold"
LEDGER = Path("docs/breakwater-docks/qa/road-link-pass-progress.json")
RECEIPT = "docs/breakwater-docks/qa/n03-early-link-native.json"


def build(data, planning=False):
    old = union(data["old"]["cuts"])
    new = union(data["new"]["cuts"])
    assert old.IsValid() and new.IsValid() and new.GetGeometryCount() == old.GetGeometryCount() == 5
    sliver = old.Difference(new).GetArea()
    assert sliver < .002 and old.Difference(new.Buffer(.003)).GetArea() < .000001, sliver
    area = new.Difference(old.Buffer(.0005))
    assert area.IsValid() and area.GetArea() > 120
    ledger = json.loads(LEDGER.read_text())
    prior = next(row for row in ledger["remaining_by_road"] if row["road"] == "N03")
    already_counted = any(row["road"] == "N03" and row["geometry"] == RECEIPT and tuple(row["new_s_m"]) == NEW
                          for row in ledger["counted_rows"])
    assert already_counted or list(NEW) in prior["unbuilt_intervals_s_m"]
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    route = next(row for row in traffic["roads"] if row["road"] == "N03")
    assert route["width_m"] == 7.3
    assert next(s for s in route["sections"] if s["type"] == "hold" and s["from_m"] >= 31.)["from_m"] > 108.25
    common, owned, land = reserve_geometry()
    guarded = common.copy()
    for group in owned.values():
        guarded.update(group)
    guarded.pop("N03")
    named = [(name, shape, shape.GetEnvelope()) for name, shape in guarded.items()]
    shapes = {"reconstructed_formation": area}
    if not planning:
        previous, actual = data["old"]["caps"], data["new"]["caps"]
        assert set(previous) == set(actual) and len(actual) == 10
        assert {k for k in previous if previous[k] != actual[k]} == {FIRST}
        shapes["outline_s31_outer_cap"] = union([actual[FIRST]])
    clearance = {}
    for key, shape in shapes.items():
        assert shape.IsValid() and land.Contains(shape) and shape.Distance(land.Boundary()) >= .40
        near = footprint_checks(shape, named, 10.)
        assert all(gap >= .40 for gap, _ in near), (key, near)
        clearance[key] = {k: round(v, 6) for v, k in near[:8]}
    return {"status": "PROVISIONAL_GENERATOR_ONLY" if planning else "EXACT_CLOSED_N03_EARLY_JOIN",
            "new_s_m": NEW, "new_metres": 2.5, "combined_hard_s_m": [31., 107.],
            "combined_metres": 76., "new_relative_to_arm_formation_m2": round(area.GetArea(), 6),
            "previous_arm_resampling_sliver_m2": round(sliver, 9),
            "protected_footprints": len(named), "nearest_protected_m": clearance}


if __name__ == "__main__":
    print(json.dumps(build(json.loads(Path(sys.argv[1]).read_text()), "--planning" in sys.argv), indent=2))
