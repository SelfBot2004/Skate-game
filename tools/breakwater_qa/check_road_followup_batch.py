"""Measure new closed road lengths without recounting the first batch."""
from pathlib import Path
from collections import defaultdict
from decimal import Decimal
import argparse
import json
import re

from road_additive_batch import D, mk_index, measure, runtime_claims, runtime_formation_audit, sub

PROJECT=Path("examples/breakwater_r74")
FIRST=PROJECT/"road_batch"
SECOND=PROJECT/"road_batch_followup"
FIXTURE=SECOND/"BreakwaterRoadBatchFollowupQA.tscn"
OUT=Path("docs/breakwater-docks/qa/road-batch-followup-plan.json")


def verify():
    # First-pass Godot auto-discovery is preserved by keeping new manifests
    # out of its *_spans.json set, and the follow-up's ordering is explicit.
    first=list(sorted(FIRST.glob("*_spans.json")))
    staged=re.findall(r'"res://(.*?\.json)"',FIXTURE.read_text())
    assert len(first)==5 and [Path(x) for x in staged[:5]]==first, "first road batch inputs changed"
    extra=[Path(x) for x in staged[5:]]
    assert len(extra)==2 and set(first).isdisjoint(extra) and len(set(extra))==2
    idx=mk_index()
    old=runtime_claims(first)
    new=runtime_claims(extra)
    grouped=defaultdict(list)
    for row in old: grouped[row["road"]].append(row["hard_s_m"])
    ids={x["id"] for x in old}
    seen=defaultdict(list)
    report=[]
    for entry in new:
        road=entry["road"]
        assert entry["id"] not in ids, entry
        ids.add(entry["id"])
        rec=idx[road]
        raw=[entry["hard_s_m"]]
        width=measure(raw)
        assert measure(sub(raw,rec["previously_built"]+rec["holds"]+grouped[road]+seen[road]))==width, entry
        seen[road]+=raw
        report.append(dict(entry,unique_new_m=float(width),survey_width_m=rec["width_m"]))
    cross=runtime_formation_audit(idx,old+new)
    assert not cross["station_issues"] and not cross["pair_issues"],cross
    total=sum((measure(v) for v in seen.values()),Decimal(0))
    before=sum((measure(v) for v in grouped.values()),Decimal(0))
    assert before==D("584.75"),before
    return {"status":"plan checks only, not a native or route-release result",
        "prior_public_batch_m":float(before),"new_additive_m":float(total),
        "rows":report,"shared_formation_clearance":cross,
        "open_junctions":0}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    text=json.dumps(verify(),indent=2)+"\n"
    if a.verify and OUT.read_text()!=text:
        raise SystemExit("Follow-up audited source or interval count changed")
    print(text,end="")

if __name__=="__main__": main()
