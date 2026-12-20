"""Conservative whole-prop bounds against W6-B14 and surveyed reservations."""
import argparse
import json
from pathlib import Path

from east_link_reservations import guards
from next_road_spans import CLEAR, get, line, polygon
from n08_gap_screen import authored_at, station_grid, shift, strip
from w6_b14_pavement_screen import axis


def check(log: Path):
    marker = "B14_FRONTAGE_GATE "
    entries = [json.loads(row[len(marker):]) for row in log.read_text().splitlines()
               if row.startswith(marker)]
    if len(entries) != 1 or len(entries[0].get("models", [])) != 3:
        raise ValueError("Expected exactly one mounted run with three props")
    native = entries[0]
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    shapes = guards("N08", traffic)
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    for rec in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(rec["ends"]):
            shapes[f'{rec["id"]}:{i+1}'] = line(ends).Buffer(
                6. if rec["id"] == "PC49" else .50, 24)
    survey = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    profile = next(r["stations_m_x_z_y"] for r in survey["road_profiles"] if r["id"] == "N08")

    def base(s):
        return authored_at(profile, s)[0]

    def n08(s):
        t = max(0., min(1., (s-104.)/15.))
        return shift(base, s, -.74*t**3*(10.+t*(-15.+6.*t)))

    shapes["N08NativeContinuousFormation"] = strip(
        n08, station_grid(92.25, 152.75, .075), -6.11, 4.33)
    shapes["W6B14NativePavement"] = strip(axis, station_grid(236.5, 253., .025), -1.16, 1.16)
    land = polygon(plan["land_polygon"])
    items = []
    footprints = []
    for rec in native["models"]:
        ax, az, bx, bz = rec["bounds"]
        g = polygon([(ax, az), (bx, az), (bx, bz), (ax, bz)])
        order = sorted((g.Distance(guard), label) for label, guard in shapes.items())
        hot = ("W6B14NativePavement", "PC49:1", "N08NativeContinuousFormation", "ACC-B14")
        first = dict((label, round(d, 6)) for d, label in order[:5])
        for label in hot:
            first[label] = round(g.Distance(shapes[label]), 6)
        passed = land.Contains(g) and order[0][0] >= CLEAR
        items.append(dict(id=rec["id"], nearest_m=first, passes=passed))
        footprints.append(g)
    separation = min(a.Distance(b) for i, a in enumerate(footprints) for b in footprints[i+1:])
    return dict(native=native, screened_features=len(shapes), model_to_model_clearance_m=round(separation, 6),
                layout=items, passes=(not native["failures"] and native["caps"] == 80
                                      and all(r["passes"] for r in items) and separation >= CLEAR))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("log", type=Path)
    result = check(parser.parse_args().log)
    print(json.dumps(result, indent=2))
    return int(not result["passes"])


if __name__ == "__main__":
    raise SystemExit(main())
