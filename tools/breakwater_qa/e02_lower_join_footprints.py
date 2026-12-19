"""Audit exact emitted E02 lower-road surfaces and stop panels; no release gate."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from east_link_reservations import guards
from next_road_spans import footprint_checks, get


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("native", type=Path)
    args = cli.parse_args()
    measured = json.loads(args.native.read_text())
    holds = guards("E02", get("R7_2_Traffic_and_Detail_Register.json"))
    candidate = {}
    for name, key in (
            ("new_gap", "new_cut"), ("full_formation", "all_cuts"), ("far_panels", "exact_far_caps")):
        areas = measured[key]
        found = union(areas)
        if found.IsEmpty() or not found.IsValid():
            raise ValueError(f"{name}: missing clean emitted footprints")
        if name != "far_panels" and found.GetGeometryName() != "POLYGON":
            raise ValueError(f"{name}: discontinuous combined land take")
        if name == "far_panels" and len(areas) != 2:
            raise ValueError("Missing original two physical outer closures")
        sep = footprint_checks(found, [(k,v,v.GetEnvelope()) for k,v in holds.items()],16.)
        candidate[name] = {
            "area_m2": round(found.GetArea(),6),
            "minimum_clearance_m": round(sep[0][0],6),
            "closest": sep[0][1],
            "closest_m": {k:round(d,6) for d,k in sep[:10]},
            "passes": sep[0][0] >= .40,
        }
    result = {"status": "CLOSED_NATIVE_LINK_ONLY", "new_hard_s_m": [17.,22.25], "joined_hard_s_m": [10.,31.],
              "protected_footprints": len(holds), "checks": candidate,
              "passes": all(row["passes"] for row in candidate.values())}
    print(json.dumps(result, indent=2))
    return int(not result["passes"])


if __name__ == "__main__":
    raise SystemExit(main())
