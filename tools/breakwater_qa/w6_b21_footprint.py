"""Verify native W6-B21 paving and work-panel exports against protected space."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import ADVISORY, get, line, point, polygon, site

ROOT = Path(__file__).resolve().parents[2]
SPANS = {"B21WorkshopWest", "B21WorkshopMiddle", "B21WorkshopFrontage"}
MIN_CLEARANCE_M = .4


def load(file):
    return json.loads(Path(file).read_text())


def screen(walk, route, expected_spans):
    if walk.keys() != expected_spans or any(len(row["caps"]) != 2 for row in walk.values()):
        raise ValueError(f"Unexpected {route} layout or cap count.")
    reservations = {}
    for row in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if row["layer"] not in ADVISORY and row["id"] != route:
            g = site(row)
            if g is not None and not g.IsEmpty():
                reservations[row["id"]] = g if g.IsValid() else g.MakeValid()
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    for row in traffic["junctions"]:
        reservations[row["id"]] = point(row["point_xz"]).Buffer(8, 24)
    for row in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(row["ends"], 1):
            reservations[f'{row["id"]}:{i}'] = line(ends).Buffer(6, 24)
    reg = get("R7_4_Integration_and_Stunt_Register.json")
    for row in reg["ground_stunt_assembly_register"]:
        reservations[row["id"] + "-actual"] = polygon(row["envelope_polygon_xz"])
        reservations[row["id"] + "-access"] = line(row["access_link_xz"]).Buffer(.29)
    # Real scoped junction pad, in addition to the protected design buffer.
    stage = ROOT / "examples/breakwater_r74"
    reservations["native:J20-workshop-pad"] = polygon(load(stage / "j20_preview/j20-surface.json")["formation_xz"])
    actual = {key: union(row["cut"] + row["caps"]) for key, row in walk.items()}
    reports = {}
    for key, g in actual.items():
        if not g.IsValid() or g.IsEmpty():
            raise ValueError(f"{key}: invalid exact native footprint")
        other = {k: gg for k, gg in actual.items() if key != k}
        tests = reservations | other
        dist = sorted((g.Distance(target), name) for name, target in tests.items())
        reports[key] = {
            "footprint_m2": round(g.GetArea(), 6),
            "nearest_m": {name: round(d, 6) for d, name in dist[:6]},
            "reserves_checked": len(tests), "passes": dist[0][0] >= MIN_CLEARANCE_M,
        }
    ok = all(r["passes"] for r in reports.values())
    return {"status": route.replace("-", "_") + "_NATIVE_CLOSED_FOOTWAY_ONLY",
            "minimum_gate_m": MIN_CLEARANCE_M, "passes": ok, "spans": reports}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("witness", type=Path)
    a = p.parse_args()
    report = screen(load(a.witness), "W6-B21", SPANS)
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report["passes"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
