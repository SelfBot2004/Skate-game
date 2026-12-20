#!/usr/bin/env python3
"""Screen J16's surveyed footprint without approving a physical crossing."""
import json
import math

from east_link_reservations import guards
from next_road_spans import get, polygon


def screen():
    master = {r["id"]: r for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]}
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    node = next(r for r in traffic["junctions"] if r["id"] == "J16")
    x, z = node["point_xz"]

    def arm(road, lo, hi, left, right):
        rows = master[road]["points"]
        back = road == "E01"
        assert rows[-1 if back else 0] == [x, z]
        xx, zz = rows[-2 if back else 1]
        d = math.hypot(xx-x, zz-z)
        ux, uz = (xx-x)/d, (zz-z)/d
        return polygon([(x+s*ux-u*uz, z+s*uz+u*ux)
                        for s, u in [(lo,-right), (hi,-right), (hi,left), (lo,left)]])

    cfg = {"E01": [11.723,4.4,6.26], "E02": [10.,6.26,6.26], "E04": [15.5,5.61,3.22]}
    pads = [arm(r, 0, *cfg[r]) for r in cfg]
    formation = pads[0].Union(pads[1]).Union(pads[2])
    asphalt = [arm(r, 0, cfg[r][0], master[r]["width"]/2, master[r]["width"]/2) for r in cfg]
    hard = asphalt[0].Union(asphalt[1]).Union(asphalt[2])
    assert formation.IsValid() and formation.GetGeometryName() == "POLYGON"
    assert hard.Difference(formation).GetArea() == 0
    protected = guards("E04", traffic)
    shared = {"E01", "E02", "J16", "P71-D"}
    nearest = sorted((formation.Distance(g), k) for k, g in protected.items() if k not in shared)
    drive = protected["P71-D"]
    candidate = arm("E04", 8.5, 15.5, 5.61, 3.22)
    assert nearest[0][1] == "P71" and nearest[0][0] >= .40
    assert hard.Intersection(drive).GetArea() > 24.
    return dict(scope="Held survey plan only; no construction or access approval.",
                arms_length_left_right_m=cfg, formation_wkt=formation.ExportToWkt(),
                asphalt_wkt=hard.ExportToWkt(), formation_m2=formation.GetArea(),
                asphalt_m2=hard.GetArea(), protected_guard_count=len(protected),
                nearest_unshared_m=[[k, d] for d, k in nearest[:6]],
                shared_unapproved_plan_m2={k: formation.Intersection(protected[k]).GetArea() for k in sorted(shared)},
                p71_d_asphalt_overlap_m2=hard.Intersection(drive).GetArea(),
                e04_outside_j16_disk_m=candidate.Distance(protected["J16"]),
                e04_outside_p71_d_overlap_m2=candidate.Intersection(drive).GetArea(),
                e04_after_drive_before_old_fade={"s_m":[13.901,14.25],
                    "drive_m":arm("E04",13.901,14.25,5.61,3.22).Distance(drive)})


if __name__ == "__main__":
    print(json.dumps(screen(), indent=2))
