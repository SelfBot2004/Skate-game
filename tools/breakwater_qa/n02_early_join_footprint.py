#!/usr/bin/env python3
"""Independent GIS check of the native s16.75–19.75 N02 join polygons."""
import argparse
import hashlib
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import CLEAR, footprint_checks
from road_followup_audit import reserve_geometry


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("footprint", type=Path)
    args = parser.parse_args()
    raw = args.footprint.read_bytes()
    rings = json.loads(raw)
    if not isinstance(rings, list) or len(rings) < 14 or any(len(row) != 4 for row in rings):
        raise ValueError("Expected exact native bridge formation polygons.")
    g = union(rings)
    if g.IsEmpty() or not g.IsValid():
        raise ValueError("Invalid bridge formation union.")
    common, widened, land = reserve_geometry()
    guards = common | widened["N02"]
    guards.pop("N02")
    rows = footprint_checks(g, [(k, a, a.GetEnvelope()) for k, a in guards.items()], 8.)
    ok = land.Contains(g) and land.Boundary().Distance(g) >= CLEAR and (not rows or rows[0][0] >= CLEAR)
    report = {
        "status": "NATIVE_JOIN_FORMATION_FOOTPRINT_ONLY",
        "new_gap_station_m": [16.75, 19.75],
        "new_length_m": 3.0,
        "passes": ok,
        "footprint_sha256": hashlib.sha256(raw).hexdigest(),
        "exact_polygon_count": len(rings),
        "footprint_m2": round(g.GetArea(), 6),
        "checked_plan_reserves": len(guards),
        "minimum_clearance_gate_m": CLEAR,
        "nearest_m": {k: round(d, 6) for d, k in rows[:10]},
    }
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
