"""Independently check native B02/B09 waiting furniture against protected plan envelopes."""
import argparse
import json
from pathlib import Path

from next_road_spans import ADVISORY, get, line, point, polygon, rect, site

TARGET = Path("docs/breakwater-docks/qa/arrival-pause-pockets.json")
MINIMUM = .40


def analyze(native):
    if native["errors"] or len(native["placements"]) != 4:
        raise ValueError(f"Failed native arrival evidence: {native}")
    guards = {}
    for q in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        g = None if q["layer"] in ADVISORY else site(q)
        if g is not None and not g.IsEmpty():
            guards[q["id"]] = g if g.IsValid() else g.MakeValid()
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    for q in traffic["junctions"]:
        guards[q["id"]] = point(q["point_xz"]).Buffer(8., 24)
    for q in traffic["physical_crossing_candidates"]:
        for i, seg in enumerate(q["ends"]):
            guards[f'{q["id"]}-{i+1}'] = line(seg).Buffer(6., 24)
    for q in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        guards[q["id"]+"-actual"] = polygon(q["envelope_polygon_xz"])
        guards[q["id"]+"-access"] = line(q["access_link_xz"]).Buffer(.29, 24)
    fitted = {}
    for name, p in native["placements"].items():
        g = rect(p["bounds_xz"])
        nearest = sorted((g.Distance(guard), key) for key, guard in guards.items())
        others = sorted(g.Distance(rect(q["bounds_xz"])) for k, q in native["placements"].items() if k != name)
        if nearest[0][0] < MINIMUM or others[0] < MINIMUM or g.Distance(guards[p["host"]]) > 7.:
            raise ValueError(f"{name}: pocket outside fit envelope: guards {nearest[:4]}, furniture {others}")
        fitted[name] = {"nearest_plan_guards_m": {k: round(d, 5) for d, k in nearest[:5]},
                        "nearest_other_furniture_m": round(others[0], 5)}
    return {
        "status": "OPT_IN_B02_B09_SIDE_POCKETS_NO_NEW_ACCESS",
        "native": native, "protected_footprints": len(guards), "minimum_clearance_m": MINIMUM,
        "register_accuracy": "A141 bins; backed waiting seats are supporting scenery, not the A131 picnic table assembly.",
        "fitted": fitted,
    }


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("log", type=Path)
    p.add_argument("--verify", action="store_true")
    arg = p.parse_args()
    prefix = "ARRIVAL_POCKETS_QA "
    row, = [json.loads(r[len(prefix):]) for r in arg.log.read_text().splitlines() if r.startswith(prefix)]
    result = json.dumps(analyze(row), indent=2) + "\n"
    if arg.verify and TARGET.read_text() != result:
        raise SystemExit("Arrival pause pocket published evidence changed")
    print(result, end="")


if __name__ == "__main__":
    main()
