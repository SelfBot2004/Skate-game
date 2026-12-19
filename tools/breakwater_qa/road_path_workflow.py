#!/usr/bin/env python3
"""Rebuild the private-free public planning queue from verified evidence."""
import argparse
import json
from pathlib import Path

from footway_pass_summary import verify as verify_footway
from road_completion_progress import native_clean

QA=Path("docs/breakwater-docks/qa")
DATA=Path("docs/breakwater-docks/R7.1")
BACKLOG=QA/"road-path-workflow-status.json"

def read(p):
    return json.loads(p.read_text())

def summarize():
    road=read(QA/"road-link-pass-progress.json")
    path_audit=read(QA/"footway-clearance-inventory.json")
    paths=read(QA/"footway-pass-summary.json")
    verify_footway(paths)
    plan=read(DATA/"R7_2_Traffic_and_Detail_Register.json")
    covered={i for row in paths["credited_fixtures"] for i in row["path_ids"]}
    surveyed={entry["id"] for entry in path_audit["paths"]}
    master=read(DATA/"Breakwater_Docks_Masterplan_R7_1.json")
    register={r["id"]:r["layer"] for r in master["items"]}
    extra=covered-surveyed
    if not extra <= register.keys():
        raise ValueError(f"Footway evidence has unregistered IDs: {sorted(extra-register.keys())}")
    preview={}
    for entry in road["junctions"]:
        name=entry["native"]
        assert Path(name).name==name and name.endswith(".json")
        raw=read(QA/name)
        for k in entry.get("native_object","").split("."):
            if k: raw=raw[k]
        native_clean(raw,name)
        preview[entry["id"]]=entry["scope"]
    junctions=[dict(id=r["id"],roads=r["roads"],closed_preview=preview.get(r["id"]),
                    ordinary_access="held") for r in plan["junctions"]]
    assert len(junctions)==len({r["id"] for r in junctions})
    crossings=[dict(id=r["id"],road=r["road"],station_m=r["chainage_m"],
                    routes=r["routes"],ordinary_access="held")
               for r in plan["physical_crossing_candidates"]]
    assert len(crossings)==len({r["id"] for r in crossings})
    rows=[]
    for r in path_audit["paths"]:
        kinds=sorted({e["kind"] for e in r["intersections"]})
        rows.append(dict(id=r["id"],label=r["label"],aligned_m=r["survey_m"],plan_width_m=r["plan_width_m"],
                         has_native_segment_evidence=r["id"] in covered,dependency_types=kinds,
                         note="Partial evidence only; do not extrapolate to full route."))
    return {
        "scope":"Coverage of surveyed work, not full-map connectivity, riding approval or real engineering certification.",
        "roads":{"count":len(road["remaining_by_road"]),
                 "screened_preview_m":road["tested_closed_preview_total_m"],"outstanding_m":road["still_unbuilt_m"],
                 "by_road":road["remaining_by_road"]},
        "paths":{"count":len(rows),"survey_alignment_m_not_deduplicated":path_audit["total_survey_m_raw"],
                 "verified_new_standalone_m":paths["total_new_footway_m"],
                 "shared_corridor_evidence_outside_path_register":{r:register[r] for r in sorted(extra)},"by_path":rows},
        "junctions":{"count":len(junctions),"closed_preview_evidence_count":len(preview),"by_site":junctions},
        "crossings":{"count":len(crossings),"by_site":crossings},
    }

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    result=json.dumps(summarize(),indent=2)+"\n"
    if a.verify and BACKLOG.read_text()!=result:
        raise SystemExit("Public road/path workflow status is stale; regenerate after evidence review.")
    print(result,end="")

if __name__=="__main__":
    main()
