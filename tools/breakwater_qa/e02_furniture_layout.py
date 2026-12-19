"""Audit actual E02 furniture bounds against native road and surveyed reserve geometry."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from east_link_reservations import guards
from n08_gap_screen import get, polygon


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("godot_log", type=Path)
    p.add_argument("native_footprint", type=Path)
    p.add_argument("--layout-only", action="store_true", help="Audit bounds from an emitted scene independently of test assertions")
    args = p.parse_args()
    prefix = "EAST_ROAD_FURNITURE "
    rows = [json.loads(line[len(prefix):]) for line in args.godot_log.read_text().splitlines() if line.startswith(prefix)]
    if len(rows) != 1 or (rows[0]["failures"] and not args.layout_only) or len(rows[0]["models"]) != 7:
        raise ValueError(f"Expected seven native furniture items without failures: {rows}")
    native = json.loads(args.native_footprint.read_text())
    if len(native.get("caps", [])) != 2 or not native.get("cut"):
        raise ValueError("Missing emitted road or cap footprints")
    track = union(native["cut"])
    caps = union(native["caps"])
    protected = guards("E02", get("R7_2_Traffic_and_Detail_Register.json"))
    protected.update(e02_trial_road=track, e02_trial_outer_caps=caps)
    audited = []
    for m in rows[0]["models"]:
        x,z,xx,zz = m["bounds"]
        footprint = polygon([(x,z),(xx,z),(xx,zz),(x,zz)])
        near = sorted((footprint.Distance(g),key) for key,g in protected.items())
        audited.append(dict(id=m["id"], pavement_clearance_m=round(footprint.Distance(track),6),
                            caps_clearance_m=round(footprint.Distance(caps),6),
                            nearest_m={key:round(d,6) for d,key in near[:4]},
                            passes=near[0][0]>=.40))
    report=dict(native=rows[0],reserved_shapes_including_road_and_caps=len(protected),
                footprint_policy="Conservative XZ bounds of the whole visible asset, including the high lamp arm.",
                assets=audited,passes=not rows[0]["failures"] and all(m["passes"] for m in audited))
    print(json.dumps(report,indent=2))
    return 0 if report["passes"] else 1


if __name__=="__main__":
    raise SystemExit(main())
