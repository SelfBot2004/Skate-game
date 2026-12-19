"""Check native E04 service join and co-mounted E02 clearance."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from east_link_reservations import guards
from next_road_spans import footprint_checks, get


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("native", type=Path)
    cli.add_argument("e02_peer", type=Path, help="exact native E02 exports from e02_lower_join_gate.gd")
    args = cli.parse_args()
    body = json.loads(args.native.read_text())
    e02 = json.loads(args.e02_peer.read_text())
    reserve = guards("E04", get("R7_2_Traffic_and_Detail_Register.json"))
    if len(e02["exact_far_caps"]) != 2:
        raise ValueError("Missing exact two E02 terminal panels")
    reserve["E02-native-formation"] = union(e02["all_cuts"])
    reserve["E02-native-caps"] = union(e02["exact_far_caps"])
    checks = {}
    for key in ("new", "whole", "caps"):
        region = union(body[key])
        if region.IsEmpty() or not region.IsValid():
            raise ValueError(f"{key}: invalid runtime export")
        if key == "caps":
            if len(body[key]) != 2:
                raise ValueError("E04 should have exactly two end stops")
        elif region.GetGeometryName() != "POLYGON":
            raise ValueError(f"{key}: discontinuous roadway")
        pairs = footprint_checks(region, [(k, g, g.GetEnvelope()) for k,g in reserve.items()], 17.)
        d, name = pairs[0]
        checks[key] = {"closest_id":name,"min_clearance_m":round(d, 6),"area_m2":round(region.GetArea(),6),
                       "closest_m":{k:round(q,6) for q,k in pairs[:10]},"passes":d>=.40}
    passes = all(x["passes"] for x in checks.values())
    print(json.dumps({"new_hard_s_m":[41.25,76.5],"joined_hard_s_m":[15.5,92.75],"guard_count":len(reserve),
                      "checks":checks,"passes":passes},indent=2))
    return int(not passes)


if __name__ == "__main__":
    raise SystemExit(main())
