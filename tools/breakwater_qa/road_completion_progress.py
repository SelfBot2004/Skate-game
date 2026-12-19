#!/usr/bin/env python3
"""Reconcile new native test intervals with the full published project ledger."""
import argparse
from collections import defaultdict
from pathlib import Path
import json

from road_completion_inventory import work_index
from road_additive_batch import D, measure, nom, sub, union

QA=Path("docs/breakwater-docks/qa")
MANIFEST=QA/"road-completion-pass-evidence.json"

def path_evidence(text):
    p=Path(text)
    if not p.is_file() or p.is_absolute() or ".." in p.parts or p.parent!=QA:
        raise ValueError(f"Use a local checked-in QA report: {text}")
    return json.loads(p.read_text())

def native_clean(data,file):
    valid=False
    found=False
    for key in ("errors","failures","issues","failure_count"):
        if key in data:
            found=True
            if data[key]: raise ValueError(f"Native proof has failures: {file} {key}")
    for key in ("checks","assertions"):
        if isinstance(data.get(key),(int,float)) and data[key]>0: valid=True
    if not found or not valid: raise ValueError(f"Missing native assertion result: {file}")

def pick(data,field):
    val=data
    for k in field.split("."):
        val=val[int(k)] if isinstance(val,list) else val[k]
    return val

def report(rows):
    idx,_=work_index()
    seen=defaultdict(list)
    items=[]
    for row in rows:
        road=row["road"]
        interval=[row["new_s_m"]]
        verdict=row["geometry"]
        proof=path_evidence(verdict["file"])
        native=pick(proof,verdict["object"]) if verdict.get("object") else proof
        native_clean(native,verdict["file"])
        expected=measure(interval)
        if field := verdict.get("proof_chainage_field"):
            chainage=pick(proof,field)
            if chainage != row["new_s_m"]:
                raise ValueError(f"Road chainage disagrees with native witness: {row}")
            measured=measure([chainage])
        elif field := verdict.get("proof_metres_field"):
            measured=pick(proof,field)
        else:
            measured=pick(native,verdict["metres_field"])
        if abs(D(measured)-expected)>D(".0001"):
            raise ValueError(f"Road length disagrees with native witness: {row}")
        body=row["barriers"]
        cops=path_evidence(body["file"])
        caps=pick(cops,body["object"]) if body.get("object") else cops
        if body.get("pass_field"):
            assert pick(caps,body["pass_field"]) is True,body
            assert int(pick(caps,body["count_field"]))>0 and not caps.get("failures") and not caps.get("errors"),body
        else:
            native_clean(caps,body["file"])
        roadrow=idx[road]
        if not (0<=D(interval[0][0])<D(interval[0][1])<=roadrow["bound"]):
            raise ValueError(f"Outside registered road extent: {row}")
        unique=sub(interval,roadrow["all_prior"]+roadrow["holds"]+seen[road])
        if measure(unique)!=expected: raise ValueError(f"Duplicate or held pavement witness: {row}")
        seen[road]+=interval
        items.append({"road":road,"new_s_m":interval[0],"unique_new_m":nom(expected),
                    "geometry":verdict["file"],"barrier_evidence":body["file"],
                    "status":"closed native preview; not a default/ride-ready route"})
    covered=D(0)
    missing=D(0)
    withheld=D(0)
    deficits=[]
    for id,x in idx.items():
        paved=union(x["all_prior"]+seen[id])
        remain=sub([(0,x["bound"])],paved)
        normal=sub(remain,x["holds"])
        covered+=measure(paved)
        missing+=measure(remain)
        withheld+=measure(remain)-measure(normal)
        deficits.append({"road":id,"tested_closed_preview_m":nom(measure(paved)),
                         "unbuilt_m":nom(measure(remain)),
                         "unbuilt_intervals_s_m":[[nom(a),nom(b)] for a,b in remain]})
    return {"scope":"Native closed-test mileage across distinct optional fixtures; not a single open network.",
            "geometry_baseline":"981841b3519d0d9db75962991bbecca7edf46a50",
            "new_native_m":nom(sum(map(measure,seen.values()),D(0))),
            "tested_closed_preview_total_m":nom(covered),"still_unbuilt_m":nom(missing),
            "still_unbuilt_inside_registered_holds_m":nom(withheld),"counted_rows":items,"remaining_by_road":deficits}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    out=json.dumps(report(json.loads(MANIFEST.read_text())["accepted_spans"]),indent=2)+"\n"
    if a.verify and (QA/"road-completion-progress.json").read_text()!=out:
        raise SystemExit("Native progress inventory differs from current witnesses.")
    print(out,end="")

if __name__=="__main__":main()
