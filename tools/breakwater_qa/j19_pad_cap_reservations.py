"""Check actual J19 cap footprints from native engine against unrelated holds."""
import argparse
import json
from pathlib import Path

from next_road_spans import get, line, point, polygon

MARKER = "J19_PAD_HOLDS "

def check(data):
    register = get("R7_2_Traffic_and_Detail_Register.json")
    observed = data.get("physical_cap_footprints", {})
    if len(observed) != 3:
        raise ValueError("Expected all three native J19 cap footprints")
    parks = {}
    for row in register["physical_crossing_candidates"]:
        for i, ends in enumerate(row["ends"], 1):
            parks[f"{row['id']}:{i}"] = line(ends).Buffer(6., 24)
    for row in register["junctions"]:
        if row["id"] != "J19":
            parks[row["id"]] = point(row["point_xz"]).Buffer(8., 24)
    evidence = {}
    for cap_id, cap in observed.items():
        actual = polygon(cap["xz_polygon"])
        if not actual.IsValid() or actual.GetArea() <= 0:
            raise ValueError(f"Invalid actual cap polygon: {cap_id}")
        clear = sorted((actual.Distance(g), key) for key, g in parks.items())
        evidence[cap_id] = {"nearest": [{"reservation": name, "clearance_m": round(distance, 5)} for distance, name in clear[:3]],
                            "tested": len(clear), "passed": bool(clear) and clear[0][0] >= .40}
    return {"guard_reservation_pass": all(x["passed"] for x in evidence.values()), "caps": evidence,
            "scope": "6m crossing strips, 8m unrelated junctions; no road or pedestrian opening"}

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native_log", type=Path)
    args = parser.parse_args()
    result = check(json.loads(next(x[len(MARKER):] for x in args.native_log.read_text().splitlines() if x.startswith(MARKER))))
    print(json.dumps(result, indent=2))
    raise SystemExit(not result["guard_reservation_pass"])
