"""Check exact N01 north join and reprofiled old edge against retained reserves."""
import argparse
import hashlib
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import CLEAR, footprint_checks
from road_followup_audit import reserve_geometry


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("witness", type=Path)
    a = p.parse_args()
    raw = a.witness.read_bytes()
    cuts = json.loads(raw)
    if set(cuts) != {"new_join", "reprofiled_approach", "retained_north_approach"}:
        raise ValueError("Both exact footprint regions are required.")
    common, widened, land = reserve_geometry()
    plan = common | widened["N01"]
    del plan["N01"]
    witnesses = [(k, g, g.GetEnvelope()) for k, g in plan.items()]
    report = {}
    for region, rows in cuts.items():
        g = union(rows)
        if not rows or not g.IsValid() or g.IsEmpty():
            raise ValueError(f"{region}: malformed native formation extent")
        distances = footprint_checks(g, witnesses, 8.)
        if not distances:
            raise ValueError(f"{region}: no nearest witness")
        report[region] = {
            "count": len(rows), "area_m2": round(g.GetArea(), 6),
            "nearest_m": {k: round(d, 6) for d, k in distances[:8]},
            "accepted": distances[0][0] >= CLEAR and land.Contains(g) and land.Boundary().Distance(g) >= CLEAR,
        }
    ok = all(v["accepted"] for v in report.values())
    print(json.dumps({"status": "N01_REAL_JOIN_AND_REPROFILE_FOOTPRINT_ONLY", "passes": ok,
                      "footprint_sha256": hashlib.sha256(raw).hexdigest(), "checked_reserves": len(witnesses),
                      "minimum_clearance_gate_m": CLEAR, "regions": report}, indent=2, sort_keys=True))
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
