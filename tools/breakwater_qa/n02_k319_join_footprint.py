"""Check exact N02 K3-19 bridge and prove no additional reserve overlap."""
import argparse
import hashlib
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import CLEAR, footprint_checks
from road_followup_audit import reserve_geometry


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("witness", type=Path)
    a = parser.parse_args()
    raw = a.witness.read_bytes()
    parts = json.loads(raw)
    if set(parts) != {"new_join", "original_overlap", "reprofiled_existing"}:
        raise ValueError("Joined, old and rebuilt exact polygons required.")
    new, old, revised = (union(parts[key]) for key in ("new_join", "original_overlap", "reprofiled_existing"))
    if any(g.IsEmpty() or not g.IsValid() for g in (new, old, revised)):
        raise ValueError("Malformed exact formation region.")
    common, wider, land = reserve_geometry()
    guards = common | wider["N02"]
    del guards["N02"]
    # Retessellating the same authored curve can shift its boundary by fractions
    # of a millimetre, but must not add area to any protected footprint.
    added_outside_old = revised.Difference(old)
    growth = {}
    residual = {}
    for name, g in guards.items():
        if added_outside_old.Intersects(g):
            a = added_outside_old.Intersection(g).GetArea()
            if a > 0: growth[name] = round(a, 9)
        if revised.Intersects(g):
            a = revised.Intersection(g).GetArea()
            if a > 0: residual[name] = round(a, 6)
    near = footprint_checks(new, [(k,g,g.GetEnvelope()) for k,g in guards.items()], 8.)
    ok = bool(near) and near[0][0]>=CLEAR and land.Contains(new) and land.Boundary().Distance(new)>=CLEAR and not growth
    print(json.dumps({"status":"N02_K319_BRIDGE_AND_NON_EXPANDING_OLD_EDGE", "passes": ok,
        "exact_footprint_sha256":hashlib.sha256(raw).hexdigest(),
        "checked_reserves":len(guards),"new_join_area_m2":round(new.GetArea(),6),"new_join_nearest_m":{k:round(d,6) for d,k in near[:8]},
        "legacy_reprofile_overlaps_m2":residual,"any_new_reprofile_growth_into_protected_m2":growth,
        "reprofile_total_numerical_outside_old_m2":round(added_outside_old.GetArea(),9)}, indent=2, sort_keys=True))
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
