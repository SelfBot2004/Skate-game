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

def verify(root):
    n=set()
    added=0.
    for r in root["credited_fixtures"]:
        if not isinstance(r["path_ids"],list) or not r["path_ids"] or n.intersection(r["path_ids"]):
            raise ValueError(f"Repeated or missing surveyed path IDs: {r}")
        n.update(r["path_ids"])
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
