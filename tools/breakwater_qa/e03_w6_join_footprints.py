"""Check the exact E03 W6-B21 carriageway and far closures, without opening holds."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from east_link_reservations import guards
from next_road_spans import footprint_checks, get, rect


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("native", type=Path)
    args = p.parse_args()
    measured = json.loads(args.native.read_text())
    keep = guards("E03", get("R7_2_Traffic_and_Detail_Register.json"))
    placed = json.loads(Path("docs/breakwater-docks/qa/e03-service-verge-native.json").read_text())
    for asset in placed["native"]["models"]:
        keep["existing-scene-asset:" + asset["id"]] = rect(asset["bounds"])
    details = {}
    for key in ("whole", "gap", "unchanged_caps"):
        rings = measured[key]
        q = union(rings)
        if q.IsEmpty() or not q.IsValid():
            raise ValueError(f"{key} is missing or invalid")
        if key != "unchanged_caps" and q.GetGeometryName() != "POLYGON":
            raise ValueError(f"{key} is fragmented")
        if key == "unchanged_caps" and len(rings) != 2:
            raise ValueError("Expected exactly two physical external barriers")
        choices = footprint_checks(q, [(k,g,g.GetEnvelope()) for k,g in keep.items()], 20.)
        clearance, name = choices[0]
        details[key] = {"area_m2":round(q.GetArea(),6),"closest":name,"minimum_clearance_m":round(clearance,6),
                        "closest_m":{k:round(d,6) for d,k in choices[:12]},"passes":clearance >= .40}
    print(json.dumps({"candidate_s_m":[223.25,234.25],"joined_hard_s_m":[198.75,253.5],
                      "protected_footprints":len(keep),"checks":details,
                      "passes":all(d["passes"] for d in details.values())},indent=2))
    return int(not all(d["passes"] for d in details.values()))


if __name__ == "__main__":
    raise SystemExit(main())
