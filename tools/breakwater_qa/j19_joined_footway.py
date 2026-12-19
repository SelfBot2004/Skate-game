"""Join-specific pedestrian and tactile applicability gate; does not alter the scene."""
import argparse
import json
from pathlib import Path

from j17_preflight import get

OUT=Path("docs/breakwater-docks/qa/j19-joined-footway.json")
SOURCE=Path("examples/breakwater_r74/j19_connection/j19-east-joined-surface.json")


def merge(native):
    pinned=json.loads(SOURCE.read_text())
    portal=pinned["portals"]["east"]
    far_cap=max(portal["old_caps_chainage_m"])
    applicable=sorted((q["chainage_m"],q["id"],q["point_xz"]) for q in get("R7_2_Traffic_and_Detail_Register.json")["physical_crossing_candidates"]
                      if q["road"]==portal["road"])
    assert applicable and portal["road"]=="E05"
    earliest,crossing,xz=applicable[0]
    assert crossing=="PC18" and earliest>far_cap>portal["chainage_m"]
    road=get("R74_Road_Staging_Public_Handoff.json")["E05"]
    prior=next(q for q in road if q["s_m"][0]==portal["chainage_m"])
    hard_end=prior["s_m"][1]
    formation_end=hard_end+1.25
    if native["failure_count"] or native["footway_floor_rays"]!=native["single_support_rays"]:
        raise ValueError(f"Native walk footprint not accepted: {native['errors']}")
    return dict(status="E05_J19_BOTH_FOOTWAYS_NATIVE_ONLY_NO_TACTILES_OR_CROSSING",
                tactile_reason="The seam is ordinary continuous footway on two sides. No crossing is designated within the bounded available approach.",
                designated_crossing_candidate=crossing, candidate_x_z=xz,
                candidate_station_m=earliest, east_portal_station_m=portal["chainage_m"],
                existing_far_cap_station_m=far_cap, retained_hard_end_station_m=hard_end,
                retained_feather_end_station_m=formation_end,
                gap_crossing_candidate_to_retained_formation_m=round(earliest-formation_end,6),
                distance_beyond_held_end_m=round(earliest-far_cap,6),
                distance_from_splice_portal_m=round(earliest-portal["chainage_m"],6),
                E03_held_arms_retained=2, asphalt_or_caps_modified=False,
                native=native,
                review_limit="Geometric/renderless physics proof only. Clearance capsules are fixed-position samples, not a mobility/accessibility certification, human inputs, rider test or released pedestrian access.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native_log",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    tag="J19_FOOTWAY_GATE "
    payload,=[json.loads(x[len(tag):]) for x in a.native_log.read_text().splitlines() if x.startswith(tag)]
    report=json.dumps(merge(payload),indent=2,sort_keys=True)+"\n"
    if a.verify and OUT.read_text()!=report:
        raise SystemExit("J19 footway report changed")
    print(report,end="")

if __name__=="__main__":
    main()
