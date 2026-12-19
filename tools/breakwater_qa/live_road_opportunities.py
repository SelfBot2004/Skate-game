#!/usr/bin/env python3
"""Screen full-width road-only candidates against the current verified ledger."""
import argparse
import json
from pathlib import Path

from next_road_spans import LAYOUTS, get, line, screen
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

def shared_preview_exclusions(qa):
    """Measured verified preview occupancy; exclude from independent cuts, not the road ledger."""
    def load(name):
        return json.loads((qa/name).read_text())
    j22 = load("j22-east-grade-plan.json")
    j25 = load("j25-spur-join-plan.json")
    p72 = load("e06-p72-shared-grade-native.json")
    def interval(pair):
        a,b = pair
        if not 0 <= a < b:
            raise ValueError(f"Invalid secondary preview interval: {pair}")
        return [a,b]
    return {
        "R401": [interval(j22["formation_chainages_m"]),
                 interval(j25["hard_s_m"]["R401"])],
        "R405": [interval(j25["hard_s_m"]["R405"])],
        "E06": [interval(p72["exact_footprint_audit"]["protected_shared_grade_only_stations_m"])],
    }


def vehicle_access_reserves(overlay, access):
    """Use authored physical corridor widths, not thin masterplan line defaults."""
    result = {}
    for row in overlay["terrain_profile_overrides"]:
        key = row["id"]
        if not key.startswith("VA-"):
            continue
        width = float(row["width_m"])
        points = [(x,z) for _,x,z,_ in row["stations_m_x_z_y"]]
        if width <= 0 or len(points) < 2:
            raise ValueError(f"Invalid vehicle access corridor: {key}")
        result[key] = line(points).Buffer(width/2,24)
    for row in access["vehicle_apron_connectors"]:
        key = row["id"]
        width = float(row["width"])
        if width <= 0 or len(row["points"]) < 2:
            raise ValueError(f"Invalid vehicle gate corridor: {key}")
        band = line(row["points"]).Buffer(width/2,24)
        result[key] = result[key].Union(band) if key in result else band
    return result


def calculate(min_length):
    base,_=work_index()
    latest=json.loads((QA/"road-link-pass-progress.json").read_text())
    ledger=current_stage(base,latest)
    # The no-walk option keeps full carriageway width; it is never a claim
    # that omitted walks are optional or a reason to pave over any walkway.
    options={**LAYOUTS,"both_maintenance":(.83,.83)}
    excluded=shared_preview_exclusions(QA)
    reserves=vehicle_access_reserves(get("R7_4_Integration_and_Stunt_Register.json"),
                                    get("R7_3_Whole_Map_Corrections.json"))
    result=screen(ledger_override=ledger,layouts=options,min_length=min_length,
                  preview_exclusions=excluded,extra_reserves=reserves)
    result["vehicle_gate_corridors_screened"]=sorted(reserves)
    result["uncredited_shared_preview_exclusions"]=excluded
    result["minimum_new_hard_length_m"]=min_length
    result["status"]="CURRENT_LEDGER_PLAN_OPPORTUNITIES_ONLY"
    result["referenced_closed_road_m"]=latest["tested_closed_preview_total_m"]
    result["shared_preview_caveat"]="Verified shared/partial previews exclude independent cuts over the same chainage. They do not create new full-width ledger metres or close a design gap; a deliberate one-owner joined redesign still needs separate QA."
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
