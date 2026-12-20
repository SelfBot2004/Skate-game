"""Exact projected audit of the opt-in N03 Arm5 extension; no route opens."""
import json
from pathlib import Path
import sys
from e03_west_footprint import union
from live_road_opportunities import vehicle_access_reserves
from next_road_spans import footprint_checks, get
from road_followup_audit import reserve_geometry


def audit(proof):
    assert proof["unchanged_hard_triangles"], "Original arm triangles must match exactly"
    before, after = (union(proof[k]) for k in ("prior", "candidate"))
    assert all(x.IsValid() and x.GetGeometryName() == "POLYGON" for x in (before, after))
    # Existing near-reserve geometry is not being widened. Screen only the
    # extra projected footprint, and screen the complete replacement cap.
    new = after.Difference(before.Buffer(.00001))
    common, owned, land = reserve_geometry()
    reserves = common.copy()
    for route in owned.values():
        reserves.update(route)
    reserves.pop("N03")
    for key, extra in vehicle_access_reserves(get("R7_4_Integration_and_Stunt_Register.json"),
                                               get("R7_3_Whole_Map_Corrections.json")).items():
        reserves[key] = reserves[key].Union(extra) if key in reserves else extra
    shapes = {"new_formation": new}
    if "new_cap" in proof:
        shapes["new_cap"] = union([proof["new_cap"]])
    nearest = {}
    failures = []
    for kind, shape in shapes.items():
        assert shape.IsValid() and land.Contains(shape) and shape.GetArea() > 0
        pairs = footprint_checks(shape, [(k, g, g.GetEnvelope()) for k, g in reserves.items()], 10.)
        nearest[kind] = {k: round(d, 6) for d, k in pairs[:6]}
        failures.extend({"shape": kind, "id": id, "gap_m": round(d, 6)}
                        for d, id in pairs if d < .4)
    return {"status": "EXACT_OGR_CUT_AND_CAP" if "new_cap" in proof else "EXACT_OGR_CUT_ONLY",
            "candidate_s_m": [496., 500.75], "new_hard_length_m": 4.75,
            "screened_reserves": len(reserves), "new_cut_m2": round(new.GetArea(), 6),
            "nearest_m": nearest, "clearance_failures": failures}


if __name__ == "__main__":
    log = Path(sys.argv[1]).read_text().splitlines()
    proof = json.loads(next(line.removeprefix("N03_PC27_EXPORT ") for line in log
                            if line.startswith("N03_PC27_EXPORT ")))
    report = audit(proof)
    print(json.dumps(report, indent=2))
    sys.exit(bool(report["clearance_failures"]))
