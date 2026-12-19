"""Audits emitted E06 P72 road, retained/verge assets and physical cap polygons."""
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
    keep = guards("E06", get("R7_2_Traffic_and_Detail_Register.json"))
    placed = json.loads(Path("docs/breakwater-docks/qa/e06-service-verge-native.json").read_text())
    for asset in placed["native"]["models"]:
        keep["existing-scene-asset:" + asset["id"]] = rect(asset["bounds"])
    results = {}
    for name in ("new", "whole", "cap"):
        rings = measured[name]
        g = union(rings)
        if g.IsEmpty() or not g.IsValid():
            raise ValueError(name + ": invalid emitted geometry")
        if name != "cap" and g.GetGeometryName() != "POLYGON":
            raise ValueError(name + ": must be one continuous formation")
        if name == "cap" and len(rings) != 2:
            raise ValueError(name + ": preserve far west and add one new terminal")
        closest = footprint_checks(g, [(k,x,x.GetEnvelope()) for k,x in keep.items()], 16.)
        near, label = closest[0]
        results[name] = {"area_m2":round(g.GetArea(),6),"closest":label,"minimum_clearance_m":round(near,6),
                         "closest_m":{k:round(d,6) for d,k in closest[:12]},"passes":near>=.40}
    passes = all(v["passes"] for v in results.values())
    print(json.dumps({"hard_m":[9.75,45.5],"new_hard_m":[36.5,45.5],"protected_footprints":len(keep),
                      "checks":results,"passes":passes},indent=2))
    return int(not passes)


if __name__ == "__main__":
    raise SystemExit(main())
