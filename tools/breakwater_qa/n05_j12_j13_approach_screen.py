#!/usr/bin/env python3
"""Check where N05's staged approach meets J12/PC48 and J13/PC51."""
import json
from pathlib import Path

from junction_crossing_dependencies import geometry as holds
from next_road_spans import CLEAR, footprint_checks, geometry, get
from road_followup_audit import reserve_geometry

QA = Path("docs/breakwater-docks/qa")


def screen():
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    profiles = {i["id"]: i["stations_m_x_z_y"] for i in
                get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({i["id"]: i["stations_m_x_z_y"] for i in
                     get("R7_4_Integration_and_Stunt_Register.json")["terrain_profile_overrides"]})
    held = json.loads((QA / "junction-crossing-dependencies.json").read_text())["held_records"]
    ledger = json.loads((QA / "road-link-pass-progress.json").read_text())
    n05 = next(x for x in ledger["remaining_by_road"] if x["road"] == "N05")
    spec = next(x for x in traffic["roads"] if x["road"] == "N05")
    half = spec["width_m"] / 2
    guards, _, land = reserve_geometry()
    guards.update({k: v[2] for k, v in holds(traffic).items()})
    results = []
    for site, crossing in (("J12", "PC48"), ("J13", "PC51")):
        end = held[site]["approaches"]["N05"]["projected_station_m"]
        start, gap_end = next((a, b) for a, b in n05["unbuilt_intervals_s_m"] if a < end < b)
        reserved = [(k, g, g.GetEnvelope()) for k, g in guards.items() if k not in {site, "N05"}]
        layouts = {}
        for label, left, right in (("asphalt", 0, 0), ("positive_walk", 2.61, .83),
                                   ("negative_walk", .83, 2.61), ("dual_walk", 2.61, 2.61)):
            shape = geometry(profiles["N05"], start, end, half+left, half+right, .05)
            if shape is None or not land.Contains(shape):
                raise ValueError(f"Invalid/overwater screen: {site} {label}")
            near = footprint_checks(shape, reserved, CLEAR)
            layouts[label] = {k: dict(clearance_m=round(d, 6),
                                      overlap_m2=round(shape.Intersection(guards[k]).GetArea(), 6) if d == 0 else 0)
                              for d, k in near}
        if layouts["asphalt"].get(crossing, {}).get("overlap_m2", 0) <= 0:
            raise ValueError(f"{site}: crossing conflict changed; re-evaluate owner")
        results.append(dict(junction=site, held_crossing=crossing, approach_s_m=[start,end],
                            parent_unbuilt_s_m=[start,gap_end], layouts=layouts))
    return dict(scope="Plan footprint only, no collision cuts or route opening",
                protected_shapes=len(guards), sites=results)


if __name__ == "__main__":
    print(json.dumps(screen(), indent=2))
