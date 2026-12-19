#!/usr/bin/env python3
"""Check the existing QA-only contact helper against stock E06 riding."""
import argparse
from collections import Counter
import json
import math
from pathlib import Path

from e06_contact_observations import BASELINE, PAVEMENT, read_record
from r401_contact_observations import PREFIX, summarize

FIXTURE = "res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn"
NEGATIVE = "E06_NEGATIVE_CONTROLS "
WIDE_BASELINE = BASELINE.with_name("e06-contact-wide-stock.json")


def validate_wide(run):
    expected = [
        f"{kind} {direction} s {speed:.2f} side {2.75*lane:+.2f}"
        for direction in ("higher", "lower")
        for speeds, lanes, kinds in (
            ((2.01, 3.29, 4.82, 6.63), (-.67, -.33, 0., .33, .67), ("coast", "brake")),
            ((2.24, 4.15, 5.92), (-.64, 0., .64), ("held",)),
        )
        for speed in speeds for lane in lanes for kind in kinds
    ]
    if (run["scene"] != FIXTURE or run["survey_bounds_m"] != [9.75, 36.5]
            or not run["wide"] or run["spot"] or run["trial_count"] != len(expected)
            or [t["name"] for t in run["trials"]] != expected
            or not all(t["unbraked_hold"] for t in run["trials"])
            or len(run["physical_terminal_rays"]) != 10):
        raise ValueError("Run did not use the exact E06 98-trial wide protocol")


def compact_wide_stock(run):
    validate_wide(run)
    if not run["stock_controller"] or run["qa_contact_assist"]:
        raise ValueError("Only stock runs can produce a stock baseline")
    keys = ("name", "kind", "pass", "floor_losses", "stopped", "guard_contact",
            "stop_margin_m", "wheel_ray_misses", "errors")
    return {
        **{k: run[k] for k in ("scene", "stock_controller", "qa_contact_assist",
                               "survey_bounds_m", "trial_count", "physical_terminal_rays")},
        "strict_pass": sum(t["pass"] for t in run["trials"]),
        "trials": [{k: t[k] for k in keys} for t in run["trials"]],
    }


def compare(stock, helper, baseline, negative):
    if stock["wide"]:
        validate_wide(stock)
        validate_wide(helper)
    expected_stops = (40, 18) if stock["wide"] else (18, 12)
    observations = summarize(stock, baseline, PAVEMENT)
    if (stock["scene"] != FIXTURE or helper["scene"] != FIXTURE
            or not stock["stock_controller"] or stock["qa_contact_assist"]
            or helper["stock_controller"] or not helper["qa_contact_assist"]):
        raise ValueError("Expected exact E06 fixture, with stock first and QA-only helper second")
    settings = ("survey_bounds_m", "trial_count", "wide", "spot", "physical_terminal_rays")
    if any(stock[k] != helper[k] for k in settings):
        raise ValueError("Different protocol or terminal ray results")
    if len(stock["trials"]) != len(helper["trials"]):
        raise ValueError("Trial list changed")
    if (negative["issues"] or len(negative["ollies"]) != 8
            or not all(t["passed"] and t["byte_identical"] for t in negative["ollies"])
            or not negative["drop"]["passed"] or not negative["drop"]["byte_identical"]):
        raise ValueError("Genuine airborne control failed")

    counts = Counter()
    result_trials = []
    residual = Counter()
    residual_by_kind = Counter()
    residual_foreign_body = 0
    max_residual_sweep = 0.
    wide_residual_events = []
    for a, b in zip(stock["trials"], helper["trials"]):
        if any(a[k] != b[k] for k in ("name", "kind", "start_s", "unbraked_hold")):
            raise ValueError("Trial setups differ")
        ta, tb = a["contact_motion_ticks"], b["contact_motion_ticks"]
        if not ta or not tb:
            raise ValueError("Missing position/velocity trace")
        same_motion = ta == tb
        same_trial = a == b
        if b["floor_losses"]!=len(b["loss_trace"]):
            raise ValueError("Helper contact trace was truncated")
        residual_by_kind[b["kind"]] += b["floor_losses"]
        for f in b["loss_trace"]:
            o = f["contact_inputs"]
            residual["wall_or_ceiling" if o["wall"] or o["ceiling"] else "no_wall_or_ceiling"] += 1
            sweep = f["capsule_sweep"]
            if stock["wide"]:
                wide_residual_events.append({
                    "trial": b["name"], "tick": f["tick"], "guard_tick": b["guard_tick"],
                    "wall": o["wall"], "ceiling": o["ceiling"],
                    "side_contacts": b["side_contacts"],
                    "sweep_floor": sweep.get("floor"),
                    "sweep_mm": sweep.get("travel_mm"),
                })
            if sweep.get("floor") != PAVEMENT:
                residual_foreign_body += 1
            else:
                max_residual_sweep = max(max_residual_sweep, sweep["travel_mm"])
        counts["stock_pass"] += int(a["pass"])
        counts["helper_pass"] += int(b["pass"])
        counts["new_pass"] += int(not a["pass"] and b["pass"])
        counts["regressed_pass"] += int(a["pass"] and not b["pass"])
        counts["stock_pass_motion_identical"] += int(a["pass"] and same_motion)
        counts["stock_pass_trial_identical"] += int(a["pass"] and same_trial)
        counts["stock_floor_flags"] += a["floor_losses"]
        counts["helper_floor_flags"] += b["floor_losses"]
        counts["helper_wheel_ray_misses"] += b["wheel_ray_misses"]
        counts["helper_commanded_stops"] += int(b["kind"] == "brake" and b["stopped"])
        counts["helper_terminal_stops"] += int(b["kind"] == "held" and b["stopped"] and b["guard_contact"])
        counts["helper_unexpected_contacts"] += int(b["kind"] != "held" and bool(b["side_contacts"]))
        result_trials.append(dict(
            name=a["name"], stock_pass=a["pass"], helper_pass=b["pass"],
            stock_flags=a["floor_losses"], helper_flags=b["floor_losses"],
            stock_tick_count=len(ta), helper_tick_count=len(tb), exact_motion=same_motion,
            exact_trial=same_trial, max_same_tick_position_delta_mm=round(
                1000*max(math.dist(x[:3], y[:3]) for x, y in zip(ta, tb)), 8),
            helper_errors=b["errors"],
        ))
    accepted_controls = (counts["stock_pass"] == counts["stock_pass_trial_identical"]
                         and (counts["helper_commanded_stops"], counts["helper_terminal_stops"]) == expected_stops
                         and not counts["helper_wheel_ray_misses"] and not counts["helper_unexpected_contacts"]
                         and all(x["pass"] for x in helper["physical_terminal_rays"]))
    return {
        "scope": "E06 exact survey fixture; existing helper opt-in in QA harness only",
        "stock_trials_matched": observations["stock_results_matched"],
        "totals": dict(counts), "preserved_stock_passes_and_controls": accepted_controls,
        "helper_residual_flags": dict(residual), "helper_residual_by_kind": dict(residual_by_kind),
        "min_helper_brake_margin_m": min(t["stop_margin_m"] for t in helper["trials"] if t["kind"]=="brake"), "helper_residual_foreign_or_missing_body": residual_foreign_body,
        "helper_residual_max_same_pavement_sweep_mm": max_residual_sweep,
        "control_byte_identical_ollies": len(negative["ollies"]),
        "control_byte_identical_true_drop": negative["drop"]["byte_identical"],
        **({"wide_residual_events": wide_residual_events} if stock["wide"] else {}),
        "trials": result_trials,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stock_log", type=Path)
    parser.add_argument("helper_log", type=Path)
    parser.add_argument("negative_log", type=Path)
    parser.add_argument("--wide", action="store_true", help="Compare the held 98-trial protocol")
    args = parser.parse_args()
    stock = read_record(args.stock_log, PREFIX)
    if stock["wide"] != args.wide:
        parser.error("Choose --wide only for the 98-trial protocol")
    baseline = WIDE_BASELINE if args.wide else BASELINE
    record = compare(stock, read_record(args.helper_log, PREFIX),
                     json.loads(baseline.read_text()), read_record(args.negative_log, NEGATIVE))
    print(json.dumps(record, indent=2))


if __name__ == "__main__":
    main()
