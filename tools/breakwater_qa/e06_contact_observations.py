#!/usr/bin/env python3
"""Compare E06 stock floor flags with actual support and matched reverse traffic.

Grade is measured along the surveyed travel heading from the native
carriageway normal at each sample; positive values rise in travel direction.
"""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path

from r401_contact_observations import PREFIX, summarize

PAVEMENT = "E06WorkshopCarriageway"
BASELINE = Path("docs/breakwater-docks/qa/e06-workshop-stock.json")


def read_record(path, prefix):
    records = [x[len(prefix):] for x in path.read_text().splitlines() if x.startswith(prefix)]
    if len(records) != 1:
        raise ValueError(f"Expected one {prefix.strip()} record in {path.name}")
    return json.loads(records[0])


def span(values):
    return [round(min(values), 8), round(max(values), 8)] if values else None


def observe(run, baseline):
    stock = summarize(run, baseline, PAVEMENT)
    windows = defaultdict(lambda: defaultdict(list))
    groups = defaultdict(list)
    for trial in run["trials"]:
        kind, direction, _, speed, _, lane = trial["name"].split()
        if direction not in {"higher", "lower"} or kind != trial["kind"]:
            raise ValueError("Bad trial name")
        flags = {f["tick"]: f for f in trial["loss_trace"]}
        seen = set()
        for tick, station, floor, prev, braking, grade, supported, dy in trial["contact_grade_ticks"]:
            if not floor:
                flag = flags[tick]
                if flag["station"] != station or int(flag["contact_inputs"]["previous_floor"]) != prev:
                    raise ValueError("Contact trace disagrees")
                seen.add(tick)
                groups[direction].append((grade, supported, flag))
            phase = ("brake_applied" if braking else "brake_approach") if kind == "brake" else kind
            if supported:
                key = (phase, speed, lane, math.floor(station))
                windows[key][direction].append((floor, grade, dy))
        if seen != set(flags):
            raise ValueError("Missing trace flags")
    overlap = {k: d for k, d in windows.items() if len(d) == 2}
    result = {}
    for direction in ("higher", "lower"):
        group = groups[direction]
        matches = [t for w in overlap.values() for t in w[direction]]
        result[direction] = {
            "all_flags": len(group),
            "flags_with_exact_ground_body": sum(supported for _, supported, _ in group),
            "flags_with_positive_road_grade": sum(grade is not None and grade > 0 for grade, _, _ in group),
            "flag_road_grade_pct_range": span([grade for grade, _, _ in group if grade is not None]),
            "flag_station_m_range": span([flag["station"] for _, _, flag in group]),
            "same_phase_speed_lane_one_m_bins": len(overlap),
            "matched_bin_ticks": len(matches),
            "matched_bin_flags": sum(not floor for floor, _, _ in matches),
            "matched_bin_grade_pct_range": span([grade for _, grade, _ in matches if grade is not None]),
        }
    return {"stock_results_matched": stock["stock_results_matched"],
            "strict_pass": stock["strict_pass"], "by_phase": stock["by_phase"],
            "directions": result}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--baseline", type=Path, default=BASELINE)
    parser.add_argument("--negative-log", type=Path)
    args = parser.parse_args()
    result = observe(read_record(args.log, PREFIX), json.loads(args.baseline.read_text()))
    if args.negative_log:
        negative = read_record(args.negative_log, "E06_NEGATIVE_CONTROLS ")
        if (negative["issues"] or len(negative["ollies"]) != 8
                or not all(r["passed"] for r in negative["ollies"]) or not negative["drop"]["passed"]):
            raise ValueError("E06 negative controls failed")
        result["negative_controls"] = negative
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
