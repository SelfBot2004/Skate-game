"""E06 held P72 driveway proof, distinguishing protected pad from ordinary road."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from east_link_reservations import guards
from next_road_spans import footprint_checks, get, rect


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native", type=Path)
    args = parser.parse_args()
    data = json.loads(args.native.read_text())
    keep = guards("E06", get("R7_2_Traffic_and_Detail_Register.json"))
    existing = json.loads(Path("docs/breakwater-docks/qa/e06-service-verge-native.json").read_text())
    for asset in existing["native"]["models"]:
        keep["existing-asset:" + asset["id"]] = rect(asset["bounds"])
    native = {key: union(data[key]) for key in ("whole","protected_shared","roadonly_a","roadonly_b","caps")}
    if len(data["caps"]) != 3 or any(x.IsEmpty() or not x.IsValid() for x in native.values()):
        raise ValueError("Missing clean hosted terrain or physical closures")
    pad = native["protected_shared"]
    parking = keep["P72"]
    driveway = keep["P72-D"]
    full = native["whole"]
    ordinary = {
        "ordinary_lower": native["roadonly_a"],
        "ordinary_upper": native["roadonly_b"],
    }
    extra = "P72-D"
    def proximity(other, names):
        options = footprint_checks(other, [(k,v,v.GetEnvelope()) for k,v in keep.items() if k in names], 16.)
        nearest, guard = options[0]
        return {"closest":guard,"minimum_clearance_m":round(nearest,6),
                "nearest_m": {k:round(d,6) for d,k in options[:10]},"passes":nearest>=.40}
    surrounding = proximity(full, set(keep)-{"P72",extra})
    ordinary_checks = {name:proximity(g,set(keep)) for name,g in ordinary.items()}
    cap_checks = proximity(native["caps"],set(keep)-{extra})
    parking_overlap = full.Intersection(parking).GetArea()
    outside_shared_overlap = full.Difference(pad).Intersection(driveway).GetArea()
    overall_overlap = full.Intersection(driveway).GetArea()
    explicit = {
        "native_parking_setback_m": round(full.Distance(parking),6),
        "parking_intersection_m2":round(parking_overlap,8),
        "driveway_reserved_intersection_in_held_pad_m2":round(overall_overlap,6),
        "driveway_reserved_intersection_outside_held_pad_m2":round(outside_shared_overlap,8),
        "passes":parking_overlap<.000001 and outside_shared_overlap<.000001
                 and .015<=full.Distance(parking)<=.05 and overall_overlap>0.,
    }
    passed = surrounding["passes"] and cap_checks["passes"] and explicit["passes"] and all(r["passes"] for r in ordinary_checks.values())
    print(json.dumps({
        "status":"OPT_IN_HELD_SHARED_GRADE_NO_DRIVEWAY_RELEASE",
        "road_only_candidate_stations_m":[[45.5,47.0],[53.0,55.75]],
        "protected_shared_grade_only_stations_m":[47.0,53.0],
        "protected_reservations":len(keep),
        "ordinary":ordinary_checks,"other_full_formation_reserves":surrounding,
        "cap_reservations_excluding_only_the_intentionally_held_driveway":cap_checks,
        "named_shared_interface":explicit,"passes":passed},indent=2))
    return int(not passed)


if __name__ == "__main__":
    raise SystemExit(main())
