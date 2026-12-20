#!/usr/bin/env python3
"""Reconcile closed-footway metre counts with their recorded native gates."""
import argparse
import json
import math
from pathlib import Path

QA = Path("docs/breakwater-docks/qa")

def value(row, field):
    for key in field.split("."):
        row=row[key]
    return row

def register_coverage(seen, fixture):
    ids=fixture["path_ids"]
    if not isinstance(ids,list) or not ids or len(ids)!=len(set(ids)):
        raise ValueError(f"Missing or repeated surveyed path IDs inside fixture: {fixture}")
    intervals=fixture.get("coverage_intervals")
    if intervals is None:
        if any(k in seen for k in ids):
            raise ValueError(f"Repeated path needs disjoint measured coverage intervals: {ids}")
        for k in ids:
            seen[k]=None
        return
    if not isinstance(intervals,list) or {r["path"] for r in intervals}!=set(ids):
        raise ValueError(f"Coverage intervals do not cover the fixture's survey IDs: {ids}")
    credited=0.
    for r in intervals:
        key=r["path"]
        axis=r["axis"]
        a,b=r["limits_m"]
        m=r["credited_m"]
        if axis not in {"world_x","world_z","plan_chainage"} or not all(math.isfinite(v) for v in (a,b,m)) or b<=a or m<=0:
            raise ValueError(f"Invalid measured path interval: {r}")
        if axis=="plan_chainage" and (a < -1e-7 or not math.isclose(b-a,m,rel_tol=0.,abs_tol=.001)):
            raise ValueError(f"Invalid station credit for measured survey interval: {r}")
        if key in seen:
            prior=seen[key]
            if prior is None or any(k!=axis or min(y,b)>max(x,a)+1e-7 for k,x,y in prior):
                raise ValueError(f"Overlapping or incompatible path evidence: {r}")
        seen.setdefault(key,[]).append((axis,a,b))
        credited+=m
    if not math.isclose(credited,fixture["added_footway_m"],abs_tol=.001):
        raise ValueError(f"Paths' interval credits do not match native total: {ids}")

def verify(root):
    n={}
    added=0.
    for r in root["credited_fixtures"]:
        register_coverage(n,r)
        q=QA/r["native_report"]
        if q.parent!=QA or q.suffix!=".json":
            raise ValueError("Expected a local native JSON report")
        proof=json.loads(q.read_text())
        if r.get("native_object"):
            proof=value(proof,r["native_object"])
        if value(proof,r["error_field"]) or value(proof,r["check_field"])<1:
            raise ValueError(f"Native checks did not pass: {q}")
        if not math.isclose(value(proof,r["metres_field"]), r["added_footway_m"], abs_tol=.001):
            raise ValueError(f"Build length does not match native witness: {q}")
        if min(r["clear_width_m"])<1.8:
            raise ValueError(f"Footway lacks the documented clear width: {q}")
        added+=r["added_footway_m"]
    if not math.isclose(added,root["total_new_footway_m"],abs_tol=.001):
        raise ValueError("Recorded total does not match native evidence")
    if root["added_road_centreline_m"]!=0 or root["new_crossing_releases"]!=0:
        raise ValueError("Closed-only pass must not claim any live access or centreline metres")

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("manifest",nargs="?",type=Path,default=QA/"footway-pass-summary.json")
    a=p.parse_args()
    d=json.loads(a.manifest.read_text())
    verify(d)
    print(f"{d['total_new_footway_m']:.3f} m of native closed footways across {len(d['credited_fixtures'])} fixtures")

if __name__=="__main__":main()
