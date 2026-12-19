"""Validate actual mounted native triangle footprints against mapped reserves."""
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
    data = json.loads(args.native.read_text())
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    reserves = guards("E05", traffic)
    near = [(k, v, v.GetEnvelope()) for k, v in reserves.items()]
    checks = {}
    for name in ("whole", "asphalt", "caps"):
        polygon = union(data[name])
        if polygon.IsEmpty() or not polygon.IsValid():
            raise ValueError(f"Bad emitted {name} footprint")
        if name != "caps" and polygon.GetGeometryName() != "POLYGON":
            raise ValueError(f"Fragmented emitted {name} footprint")
        if name == "caps" and len(data[name]) != 2:
            raise ValueError("Expected exactly two physical end panels")
        nearest = footprint_checks(polygon, near, 20.)
        checks[name] = dict(area_m2=round(polygon.GetArea(), 6),
                            nearest_m={k: round(d, 6) for d, k in nearest[:10]},
                            passes=nearest[0][0] >= .40)
    passes = all(row["passes"] for row in checks.values())
    print(json.dumps(dict(span_s_m=[10., 31.], additions_s_m=[[10., 12.25], [27.75, 31.]],
                          reservations=len(reserves), checks=checks, passes=passes), indent=2))
    return int(not passes)


if __name__ == "__main__":
    raise SystemExit(main())
