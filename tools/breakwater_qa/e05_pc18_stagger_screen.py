"""Test compact actual-source endpoint sweep before first protected crossing."""
import json
import sys

from east_link_reservations import guards
from next_road_spans import get, line, point


def audit(native):
    guards_by_id = guards("E05", get("R7_2_Traffic_and_Detail_Register.json"))
    paths = ("K3-07", "PC18:1")
    out = {}
    for sample in native["samples"]:
        for row in sample["rows"]:
            u = str(row["u_m"])
            a, b = row["start_xz"], row["end_xz"]
            chord = line([a,b])
            r = out.setdefault(u, {"start_xz":a, "first_feasible":None,
                                  "first_protected":{}, "first_clear_feasible":None})
            touches = []
            for path in paths:
                shape=guards_by_id[path]
                if not chord.Intersects(shape):
                    continue
                touches.append(path)
                overlap=chord.Intersection(shape)
                # A line intersection's distance from its origin is the first crossing
                # along that tested chord (zero when starting within the hold).
                hit_distance = point(a).Distance(overlap)
                r["first_protected"].setdefault(path, {"distance_along_chord_m":hit_distance,
                    "probe_length_m":sample["length_m"], "probe_end_xz":b})
            if row["average_grade_pct"] <= native["grade_limit_pct"]:
                candidate={"station_delta_m":sample["length_m"],"end_xz":b,
                           "chord_grade_pct":row["average_grade_pct"],"touches":touches}
                if r["first_feasible"] is None:
                    r["first_feasible"]=candidate
                if "K3-07" not in touches and r["first_clear_feasible"] is None:
                    r["first_clear_feasible"]=candidate
    return {"scope":"Godot source endpoints at .025m steps; necessary chord grade; straight chord intersection only. PC18 is reported even when an endpoint can avoid K3-07. No constructed mesh or closure change.",
            "hard_end_s_m":native["hard_end_s_m"],"offsets":out}


if __name__ == "__main__":
    print(json.dumps(audit(json.load(sys.stdin)), indent=2, sort_keys=True))
