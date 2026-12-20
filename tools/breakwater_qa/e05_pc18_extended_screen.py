"""Screen the full authored E05 kerb-grade envelope; no native geometry."""
import json
from pathlib import Path

from east_link_reservations import guards
from next_road_spans import geometry, get


def audit():
    road = next(r["stations_m_x_z_y"] for r in
                get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]
                if r["id"] == "E05")
    evidence = Path("docs/breakwater-docks/qa")
    grade = json.loads((evidence / "e05-pc18-authored-grade.json").read_text())
    previous = json.loads((evidence / "e05-pc18-partition.json").read_text())
    a, mid = previous["road_s_m"]
    b = max(side["taper_limits_s_m"][1] for side in grade["sides"].values())
    # Match the original partition's conservative symmetric formation width.
    envelopes = {
        "previous_formation": geometry(road, a, mid, 6.11, 6.11, .025),
        "extended_formation": geometry(road, a, b, 6.11, 6.11, .025),
        "added_taper_formation": geometry(road, mid, b, 6.11, 6.11, .025),
        "extended_asphalt": geometry(road, a, b, 3.5, 3.5, .025),
    }
    for direction, side in sorted(grade["sides"].items()):
        # The outer 160 mm kerb strip is examined independently of asphalt.
        left, right = (3.66, -3.5) if float(direction) > 0 else (-3.5, 3.66)
        for name in ("opening", "taper_limits"):
            lo, hi = side[name + "_s_m"]
            envelopes[f"kerb_{direction}_{name}"] = geometry(road, lo, hi, left, right, .025)
    reserved = guards("E05", get("R7_2_Traffic_and_Detail_Register.json"))
    explicit = {"K3-07", "K3-18", "PC18:1", "X71-018"}
    assert explicit <= reserved.keys()
    result = {}
    for label, footprint in envelopes.items():
        assert footprint is not None and footprint.IsValid(), label
        limits = {}
        for name, shape in sorted(reserved.items()):
            distance = footprint.Distance(shape)
            if distance < .4 or name in explicit:
                limits[name] = {"clearance_m": round(distance, 6),
                                "overlap_m2": round(footprint.Intersection(shape).GetArea(), 6)}
        result[label] = {"area_m2": round(footprint.GetArea(), 6), "guards": limits}
    return {"status": "PLAN_ONLY_NO_NATIVE_OR_CREDIT", "screened_guard_count": len(reserved),
            "existing_hard_end_and_cap_held_s_m": a, "prior_screen_end_s_m": mid,
            "extended_screen_end_s_m": b, "added_station_span_m": round(b-mid, 6),
            "screen": result}


if __name__ == "__main__":
    print(json.dumps(audit(), indent=2, sort_keys=True))
