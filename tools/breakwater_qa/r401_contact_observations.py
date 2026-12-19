#!/usr/bin/env python3
"""Summarize observational R401 contact traces without changing the gate."""
import argparse
import json
from pathlib import Path

PREFIX = "CLOSED_SURVEYED_NATIVE_RIDE "
BASELINE = "docs/breakwater-docks/qa/r401-long-stock.json"


def summarize(run, baseline, pavement="R401CentralCarriageway"):
    keys = ("stock_controller", "qa_contact_assist", "survey_bounds_m",
            "trial_count", "physical_terminal_rays")
    if (run["scene"].removeprefix("res://") != baseline["scene"].removeprefix("res://")
            or any(run[k] != baseline[k] for k in keys)):
        raise ValueError("Different scene, protocol, or cap results from stock baseline")
    if len(run["trials"]) != len(baseline["trials"]):
        raise ValueError("Trial count mismatch")
    phases = {phase: [] for phase in ("coast", "brake_approach", "brake_applied", "held")}
    per_trial = []
    for row, old in zip(run["trials"], baseline["trials"]):
        if any(row[k] != v for k, v in old.items()):
            raise ValueError(f"Stock result changed: {row['name']}")
        flags = row["loss_trace"]
        if len(flags) != row["floor_losses"]:
            raise ValueError(f"Truncated trace: {row['name']}")
        counts = {}
        for flag in flags:
            obs = flag["contact_inputs"]
            phase = row["kind"]
            if phase == "brake":
                phase = "brake_applied" if obs["brake_applied"] else "brake_approach"
            phases[phase].append(flag)
            counts[phase] = counts.get(phase, 0) + 1
        per_trial.append({"name": row["name"], "flags_by_phase": counts})
    groups = {}
    for phase, flags in phases.items():
        data = [f["contact_inputs"] for f in flags]
        travel = [d["prior_plane_normal_travel_mm"] for d in data if d["previous_floor"]]
        groups[phase] = {
            "flags": len(flags),
            "following_grounded_tick": len(travel),
            "wall_or_ceiling": sum(d["wall"] or d["ceiling"] for d in data),
            "previous_upward_velocity": sum(d["previous_velocity_y_mps"] > 0 for d in data),
            "max_world_up_travel_mm": max((d["world_vertical_travel_mm"] for d in data), default=None),
            "prior_plane_normal_travel_mm_range": [min(travel), max(travel)] if travel else None,
            "same_pavement_within_3mm": sum(
                f["capsule_sweep"].get("floor") == pavement
                and f["capsule_sweep"]["sweep_mm"] <= 3.0 for f in flags
            ),
        }
    return {"stock_results_matched": len(per_trial), "strict_pass": baseline["strict_pass"],
            "by_phase": groups, "trials": per_trial}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--baseline", type=Path, default=Path(BASELINE))
    parser.add_argument("--pavement", default="R401CentralCarriageway")
    args = parser.parse_args()
    records = [line[len(PREFIX):] for line in args.log.read_text().splitlines()
               if line.startswith(PREFIX)]
    if len(records) != 1:
        raise SystemExit("Expected one native ride JSON record")
    result = summarize(json.loads(records[0]), json.loads(args.baseline.read_text()), args.pavement)
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
