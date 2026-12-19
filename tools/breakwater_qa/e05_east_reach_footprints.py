"""Audit exact E05 bridge, extension, and native E02 WST15 separation."""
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
    reserves = guards("E05", get("R7_2_Traffic_and_Detail_Register.json"))
    e02 = data["e02_peer"]
    if len(e02["caps"]) != 2:
        raise ValueError("Missing original E02 peer closure panels")
    reserves["E02_WST15-native-formation"] = union(e02["formation"])
    reserves["E02_WST15-native-stops"] = union(e02["caps"])
    checks = {}
    for name in ("whole", "bridge", "extension", "caps"):
        item = union(data[name])
        if not item.IsValid() or item.IsEmpty():
            raise ValueError(f"{name}: physically invalid exact footprint")
        if name != "caps" and item.GetGeometryName() != "POLYGON":
            raise ValueError(f"{name}: discontinuous envelope")
        if name == "caps" and len(data[name]) != 2:
            raise ValueError("Both physical far ends required")
        nearest = footprint_checks(item, [(k,v,v.GetEnvelope()) for k,v in reserves.items()], 18.)
        d, key = nearest[0]
        checks[name] = {"area_m2":round(item.GetArea(),6),"closest_id":key,"min_clearance_m":round(d,6),
                        "nearest_m":{k:round(q,6) for q,k in nearest[:12]},"passes":d>=.40}
    passes = all(x["passes"] for x in checks.values())
    print(json.dumps({"joined_hard_s_m":[122.,177.5],"new_hard_parts_s_m":[[155.25,158.25],[170.5,177.5]],
                      "reservations":len(reserves),"checks":checks,"passes":passes},indent=2))
    return int(not passes)


if __name__ == "__main__":
    raise SystemExit(main())
