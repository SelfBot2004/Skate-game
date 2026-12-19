"""Validate exact second-wave east cut/cap polygons and additive mileage."""
import argparse
import json
from pathlib import Path

from east_batch_footprints import evidence, load

FIRST = Path("examples/breakwater_r74/road_batch")
SPEC = Path("examples/breakwater_r74/road_batch_followup/east_spans.json")
MANIFESTS = ("connectors_spans.json","east_spans.json","industrial_spans.json",
             "north_spans.json","south_spans.json")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("native",type=Path,help="East follow-up Godot cut/cap export")
    p.add_argument("prior_baseline",type=Path,help="Pass4 Godot cut/cap and prop export")
    p.add_argument("opt_in_e02",type=Path,help="Earlier opt-in E02 WST15 Godot footprint export")
    a = p.parse_args()
    source = load(a.native)
    prior = load(a.prior_baseline)
    first = [s for name in MANIFESTS for s in load(FIRST/name)["spans"]]
    latest = load(SPEC)["spans"]
    prior_actual = source["prior_batch"]
    if (len(first) != 34 or set(prior_actual["native_cuts"]) != {s["id"] for s in first}
        or len(prior_actual["caps"]) != 68 or len(prior["native_cuts"]) != 7
        or len(prior["caps"]) != 34 or len(prior["prop_aabb_xz"]) != 670):
        raise ValueError("Exact prior map evidence incomplete or wrong inventory")
    old_metres = sum(s["end_m"]-s["start_m"] for s in first)
    for s in latest:
        if any(u["road"]==s["road"] and max(u["start_m"],s["start_m"])-2.5 <
               min(u["end_m"],s["end_m"]) for u in first):
            raise ValueError(f'{s["id"]}: overlaps already-built hard surface or feather')
    for kind in ("native_cuts","caps"):
        prior[kind].update({f"first_batch:{k}":v for k,v in prior_actual[kind].items()})
    result = evidence(latest,source["candidate"],prior,load(a.opt_in_e02))
    result["previous_approved_batch_m"] = old_metres
    result["physical_scope_m"] = old_metres + result["passed_hard_surveyed_m"]
    print(json.dumps(result,indent=2))
    return 0 if result["total_hard_surveyed_m"] == result["passed_hard_surveyed_m"] else 1


if __name__=="__main__":
    raise SystemExit(main())
