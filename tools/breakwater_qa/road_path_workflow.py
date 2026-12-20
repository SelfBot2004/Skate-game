#!/usr/bin/env python3
"""Rebuild the private-free public planning queue from verified evidence."""
import argparse
import json
import math
from pathlib import Path

from footway_pass_summary import verify as verify_footway
from road_completion_progress import native_clean

QA=Path("docs/breakwater-docks/qa")
DATA=Path("docs/breakwater-docks/R7.1")
BACKLOG=QA/"road-path-workflow-status.json"
STATION_EPS=1e-7

def read(p):
    return json.loads(p.read_text())

def alignment_length(record):
    """Measure the masterplan's authored station axis without using rounded audit metres."""
    if record.get("kind")!="line" or len(record.get("points",()))<2:
        return None
    length=math.fsum(math.dist(a,b) for a,b in zip(record["points"],record["points"][1:]))
    return length if length>0 and math.isfinite(length) else None

def evidence_by_path(fixtures):
    """Attribute only credits which the already-verified fixture assigns to a path."""
    result={}
    for fixture in fixtures:
        source={"native_report":fixture["native_report"]}
        if fixture.get("native_object"):
            source["native_object"]=fixture["native_object"]
        intervals=fixture.get("coverage_intervals")
        if intervals is not None:
            for entry in intervals:
                result.setdefault(entry["path"],[]).append({
                    **source,"axis":entry["axis"],"limits_m":entry["limits_m"],
                    "credited_m":entry["credited_m"]})
        else:
            # Aggregate native evidence on multiple path IDs does not define
            # either route's individual measured length.
            credit=fixture["added_footway_m"] if len(fixture["path_ids"])==1 else None
            for path in fixture["path_ids"]:
                result.setdefault(path,[]).append({
                    **source,"axis":None,"limits_m":None,"credited_m":credit})
    return result

def path_coverage(record, evidence):
    length=alignment_length(record)
    status="no_native_evidence"
    native=0.
    verified=None
    missing=None
    if evidence:
        native=(round(math.fsum(row["credited_m"] for row in evidence),6)
                if all(row["credited_m"] is not None for row in evidence) else None)
        if any(row["axis"]!="plan_chainage" for row in evidence):
            status="native_evidence_not_stationed"
        elif length is None:
            status="no_authoritative_station_axis"
        else:
            # The fixture's credited length and station span must describe
            # the same interval, not a projection or an aggregate footprint.
            cursor=0.
            matched=[]
            gaps=[]
            status="plan_chainage"
            for entry in sorted(evidence,key=lambda row: row["limits_m"]):
                a,b=entry["limits_m"]
                if (a < -STATION_EPS or a < cursor-STATION_EPS or b > length+STATION_EPS
                        or b<=a or not math.isclose(b-a,entry["credited_m"],rel_tol=0.,abs_tol=.001)):
                    status="native_station_evidence_inconsistent"
                    break
                a=max(a,cursor)
                b=min(b,length)
                if a>cursor+STATION_EPS:
                    gaps.append([round(cursor,6),round(a,6)])
                matched.append([round(a,6),round(b,6)])
                cursor=b
            if status=="plan_chainage":
                if length>cursor+STATION_EPS:
                    gaps.append([round(cursor,6),round(length,6)])
                verified=matched
                missing=gaps
    return {
        "verified_closed_preview_m":native,
        "station_basis":status,
        "verified_station_intervals_m":verified,
        "unverified_station_intervals_m":missing,
        "native_fixture_evidence":evidence,
    }

def summarize():
    road=read(QA/"road-link-pass-progress.json")
    path_audit=read(QA/"footway-clearance-inventory.json")
    paths=read(QA/"footway-pass-summary.json")
    verify_footway(paths)
    plan=read(DATA/"R7_2_Traffic_and_Detail_Register.json")
    by_evidence=evidence_by_path(paths["credited_fixtures"])
    covered=set(by_evidence)
    surveyed={entry["id"] for entry in path_audit["paths"]}
    master=read(DATA/"Breakwater_Docks_Masterplan_R7_1.json")
    register={r["id"]:r for r in master["items"]}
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
        align=register[r["id"]]
        exact=alignment_length(align)
        if align["layer"]!="paths" or exact is None or not math.isclose(exact,r["survey_m"],rel_tol=0.,abs_tol=.001):
            raise ValueError(f"Footway inventory does not match the masterplan alignment: {r['id']}")
        kinds=sorted({e["kind"] for e in r["intersections"]})
        rows.append(dict(id=r["id"],label=r["label"],aligned_m=r["survey_m"],plan_width_m=r["plan_width_m"],
                         has_native_segment_evidence=r["id"] in covered,dependency_types=kinds,
                         **path_coverage(align,by_evidence.get(r["id"],[])),
                         note="Partial evidence only; do not extrapolate to full route."))
    shared=[]
    for key in sorted(extra):
        align=register[key]
        length=alignment_length(align)
        shared.append(dict(id=key,layer=align["layer"],aligned_m=round(length,3) if length is not None else None,
                           **path_coverage(align,by_evidence[key])))
    return {
        "scope":"Coverage of surveyed work, not full-map connectivity, riding approval or real engineering certification.",
        "roads":{"count":len(road["remaining_by_road"]),
                 "screened_preview_m":road["tested_closed_preview_total_m"],"outstanding_m":road["still_unbuilt_m"],
                 "by_road":road["remaining_by_road"]},
        "paths":{"count":len(rows),"survey_alignment_m_not_deduplicated":path_audit["total_survey_m_raw"],
                 "verified_new_standalone_m":paths["total_new_footway_m"],
                 "station_scope":"Only exact same-alignment plan chainage is complemented. Gaps are unverified stations, not certified unbuilt; null means no safe station inference. Fixture lengths are retained as published, including world-axis evidence.",
                 "shared_corridor_evidence_outside_path_register":{r:register[r]["layer"] for r in sorted(extra)},
                 "shared_corridor_station_coverage":shared,
                 "by_path":rows},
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
