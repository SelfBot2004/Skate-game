#!/usr/bin/env python3
"""Screen full-width road-only candidates against the current verified ledger."""
import argparse
import json
from pathlib import Path

from next_road_spans import LAYOUTS, screen
from road_additive_batch import union, sub, nom
from road_completion_inventory import work_index

QA=Path("docs/breakwater-docks/qa")

def current_stage(base, latest):
    source={r["road"]:r for r in latest["remaining_by_road"]}
    if set(base) != set(source):
        raise ValueError("Live ledger road IDs differ from survey")
    ledger={}
    for id,x in base.items():
        latest_missing=source[id]["unbuilt_intervals_s_m"]
        # Complement the newest remaining station gaps rather than invent
        # additional geometry or re-use older nominal data.
        staged=sub([(0,x["bound"])],latest_missing)
        if sub(x["all_prior"],staged):
            raise ValueError(f"Live ledger lost previously staged road: {id}")
        ledger[id]=[{"s_m":[nom(a),nom(b)]} for a,b in union(staged)]
    return ledger

def calculate(min_length):
    base,_=work_index()
    latest=json.loads((QA/"road-link-pass-progress.json").read_text())
    ledger=current_stage(base,latest)
    # The no-walk option keeps full carriageway width; it is never a claim
    # that omitted walks are optional or a reason to pave over any walkway.
    options={**LAYOUTS,"both_maintenance":(.83,.83)}
    result=screen(ledger_override=ledger,layouts=options,min_length=min_length)
    result["minimum_new_hard_length_m"]=min_length
    result["status"]="CURRENT_LEDGER_PLAN_OPPORTUNITIES_ONLY"
    result["referenced_closed_road_m"]=latest["tested_closed_preview_total_m"]
    result["road_only_design_caveat"]="Both-maintenance retains surveyed asphalt width while protecting all mapped footway and access footprints; no footway delivered by those rows. Retain reservations, check native occupancy and full end barriers before any build or ledger credit."
    return result

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--minimum-length",type=float,default=4.,help="Shortest independent hard section to consider in metres (default: 4).")
    opts=p.parse_args()
    if not 1. <= opts.minimum_length <= 100.:
        p.error("--minimum-length must be between 1 and 100 metres")
    result=json.dumps(calculate(opts.minimum_length),indent=2)+"\n"
    print(result,end="")

if __name__=="__main__":
    main()
