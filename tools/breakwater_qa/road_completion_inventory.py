#!/usr/bin/env python3
"""All 22 routes, all previous opt-ins credited once. Planning/geometry ledger only."""
import argparse
import json
from collections import defaultdict
from decimal import Decimal
from pathlib import Path

from road_additive_batch import BASE, D, measure, mk_index, nom, runtime_claims, sub, union
from road_followup_audit import QA, manifest_rows, plan_available
from j17_preflight import get, project

NEW_SOURCE=(
    Path("examples/breakwater_r74/road_batch/north_service_phase2.json"),
    Path("examples/breakwater_r74/road_batch_followup/east_spans.json"),
    Path("examples/breakwater_r74/road_batch_followup/reserve_spans.json"),
)

def work_index():
    roads=mk_index()
    heavy, heavy_specs = manifest_rows()
    recent=runtime_claims(NEW_SOURCE)
    native=json.loads((QA/"road-followup-native.json").read_text())
    assert not native["errors"] and native["failure_count"]==0 and not native["terrain_rejections"]
    assert len(recent)==len(native["spans"])==9 and {x["id"] for x in recent}==set(native["spans"])
    recent_by_road=defaultdict(list)
    for x in recent:
        g=native["spans"][x["id"]]
        assert x["road"]==g["road"] and x["hard_s_m"]==[g["from_m"],g["to_m"]],x["id"]
        recent_by_road[g["road"]].append(x["hard_s_m"])
    assert sum(map(measure,recent_by_road.values()))==D(native["native_claimed_metres"])==D("60.25")
    for id,r in roads.items():
        old=r["previously_built"]
        h=heavy.get(id,[])
        add=recent_by_road[id]
        spans=union(old+h+add)
        assert measure(spans)==measure(old)+measure(h)+measure(add),id
        r["all_prior"]=spans
        r["heavy"]=h
        r["recent"]=add
        r["prior_formation"]=[(a-D("1.25"),b+D("1.25")) for a,b in spans]
    return roads,heavy_specs+recent

def build(screen=False):
    roads,prior=work_index()
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    rows=[]
    for id,r in roads.items():
        missing=sub([(0,r["bound"])],r["all_prior"])
        sections=[]
        for a,b in missing:
            permitted=sub([(a,b)],r["holds"])
            hold=sub([(a,b)],permitted)
            sections.append(dict(gap_s_m=[nom(a),nom(b)],missing_m=nom(b-a),
                                 classification=("discontinuous_hold_and_nonhold" if hold and permitted else
                                                "held" if hold else "needs_independent_clearance"),
                                 currently_unbuilt_hold_parts_s_m=[[nom(lo),nom(hi)] for lo,hi in hold],
                                 outside_chainage_hold_parts_s_m=[[nom(lo),nom(hi)] for lo,hi in permitted]))
        j=[]
        for row in traffic["junctions"]:
            if id not in row["roads"]:continue
            ref,st,y=project(r["profile"],row["point_xz"])
            j.append(dict(id=row["id"],nearest_station_m=round(st,6),profile_offset_m=round(ref,6),opened=False))
        missing_len=measure(missing)
        hold_len=missing_len-measure(sub(missing,r["holds"]))
        rows.append(dict(road=id,road_class="spine" if id=="R401" or id in {"N01","N02","N03","E01","E03"} else "connector",
                         survey_m=nom(r["survey"]),old_public_m=nom(measure(r["stages"])),
                         older_trial_delta_m=nom(measure(BASE.get(id,[]))),
                         heavy_delta_m=nom(measure(r["heavy"])),followup_delta_m=nom(measure(r["recent"])),
                         unique_tested_held_preview_m=nom(measure(r["all_prior"])),
                         still_missing_m=nom(missing_len),still_missing_inside_holds_m=nom(hold_len),
                         unbuilt_outside_chainage_holds_m=nom(missing_len-hold_len),
                         merge_intervals_held_preview_s_m=[[nom(a),nom(b)] for a,b in r["all_prior"]],
                         unbuilt_intervals=sections,held_junctions=j,
                         planned_crossing_ids=[p["id"] for p in traffic["physical_crossing_candidates"] if p["road"]==id]))
    keys=[x for x,y in rows[0].items() if x.endswith("_m") and isinstance(y,(int,float))]
    totals={k:round(sum(r[k] for r in rows),6) for k in keys}
    assert totals["unique_tested_held_preview_m"]==1860.15
    assert round(totals["still_missing_m"]+totals["unique_tested_held_preview_m"],6)==totals["survey_m"]
    top=sorted((dict(road=r["road"],candidate_raw_s_m=s,raw_m=round(s[1]-s[0],6))
                for r in rows for q in r["unbuilt_intervals"] for s in q["outside_chainage_hold_parts_s_m"]),key=lambda x:-x["raw_m"])
    return dict(baseline="981841b3519d0d9db75962991bbecca7edf46a50",status="FULL_SURVEY_INVENTORY_ALL_JUNCTIONS_AND_CROSSINGS_HELD",
        scope="Station metres; merged bookkeeping intervals do not mean physically joined road or stock-rider approval; no standalone J17/J19 grade pad credited",
        totals=totals,route_count=len(rows),junctions_held=len(traffic["junctions"]),
        crossings_held=len(traffic["physical_crossing_candidates"]),native_recent_ids=sorted(x["id"] for x in prior[-9:]),
        raw_unbuilt_opportunities_ranked=top,route_deficits=rows,
        fresh_closed_geometry_candidates=plan_available(roads,prior,4.) if screen else None)

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--screen",action="store_true")
    a=p.parse_args()
    print(json.dumps(build(a.screen),indent=2))
