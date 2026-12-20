#!/usr/bin/env python3
"""Divide the exact compact N03 expansion at the N12 reserve boundary."""
import json
from j08_compact_absorb_screen import audit, SEAM, NEW_HARD

EPS_AREA_M2 = 1e-8


def calculate():
    added, hard, guards, n12_existing, land = audit(footprint_only=True)
    shared = added.Intersection(guards["N12"])
    n03_only = added.Difference(guards["N12"])
    both = shared.Union(n03_only)
    shared_hard = shared.Intersection(hard)
    conflicts = sorted(k for k, g in guards.items() if k not in ("N03","N12")
                       and added.Distance(g) < .4)
    checks = {
        "exact_union": added.SymDifference(both).GetArea() < EPS_AREA_M2,
        "no_duplicate_area": shared.Intersection(n03_only).GetArea() < EPS_AREA_M2,
        "both_zones_nonempty": min(shared.GetArea(), n03_only.GetArea()) > EPS_AREA_M2,
        "valid_topology": all(g.IsValid() for g in (shared,n03_only,both)),
        "within_land": land.Contains(both),
        "existing_n12_untouched": both.Distance(n12_existing) >= .4,
        "no_other_reserve_conflicts": not conflicts,
    }
    report = {
        "status":"PLAN_ONLY_NO_NATIVE_CUT", "unique_credit_m":0,
        "candidate_hard_station_m":[SEAM,NEW_HARD],
        "retain_original_physical_cap_at_m":394.09,
        "checks":checks, "other_conflicts":conflicts,
        "n03_exclusive_m2":round(n03_only.GetArea(),6),
        "shared_n03_n12_reserved_m2":round(shared.GetArea(),6),
        "shared_inside_new_asphalt_m2":round(shared_hard.GetArea(),6),
        "shared_outside_new_asphalt_m2":round(shared.Difference(hard).GetArea(),6),
        "added_formation_m2":round(added.GetArea(),6),
        "retained_n12_gap_m":round(both.Distance(n12_existing),6),
    }
    return report


if __name__ == "__main__":
    report = calculate()
    print(json.dumps(report,indent=2,sort_keys=True))
    raise SystemExit(not all(report["checks"].values()))
