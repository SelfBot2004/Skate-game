"""Audit all actual wall fitting bounds against protected map footprints."""
import argparse
import json
from pathlib import Path
from collections import Counter

from next_road_spans import ADVISORY, get, registered_buffers, site, rect, polygon, line

REPORT = Path("docs/breakwater-docks/qa/freight-facade-footprints.json")
EXCLUDE = {"B05": {"B05", "H05"}, "B06": {"B06"}}


def audit(path):
    samples=json.loads(path.read_text())
    totals=Counter(x["tag"] for x in samples)
    if totals!={"A105":12,"A096":154,"A097":76,"A098":8}:
        raise ValueError(f"Native asset counts have changed {totals}")
    t=get("R7_2_Traffic_and_Detail_Register.json")
    o=get("R7_4_Integration_and_Stunt_Register.json")
    props={}
    for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if r["layer"] in ADVISORY:
            continue
        p=site(r)
        if p is not None and not p.IsEmpty():
            props[r["id"]]=p if p.IsValid() else p.MakeValid()
    for group in registered_buffers(t).values():props.update(group)
    for r in o["ground_stunt_assembly_register"]:
        props[r["id"]+"-stunt"]=polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"])>1:
            props[r["id"]+"-access"]=line(r["access_link_xz"]).Buffer(.30,16)
    witnesses={}
    high_only=[]
    for x in samples:
        g=rect(x["bbox_xz"])
        if g.IsEmpty() or not g.IsValid():
            raise ValueError("Malformed native footprint")
        options=[]
        for k,p in props.items():
            if k in EXCLUDE[x["host"]]:
                continue
            a,b,c,d=g.GetEnvelope()
            aa,bb,cc,dd=p.GetEnvelope()
            if aa>b+12 or bb<a-12 or cc>d+12 or dd<c-12:
                continue
            options.append((g.Distance(p),k))
        n,k=min(options)
        if n<.40:
            # Narrowly scoped overhang: existing K5-10 never changes width
            # or collision near ground; only verified non-solid eaves high
            # above sampled native pavement can pass this exception.
            if k=="K5-10" and x["host"]=="B06" and x["tag"] in {"A096","A097"} and n>0 and not x["colliding"] and x["outside_native_ground_clearance_m"]>6.5:
                high_only.append(x["outside_native_ground_clearance_m"])
                options.sort()
                n,k=next((d0,i0) for d0,i0 in options if i0!="K5-10")
            if n<.40:
                raise ValueError(f"Native projection crosses clearance: {x} near {k} {n:.4f}")
        row=witnesses.get(x["host"],dict(count=0,nearest_other_m=999.))
        row["count"]+=1
        if n<row["nearest_other_m"]:
            row.update(nearest_other_m=round(n,6),nearest_other_id=k)
        witnesses[x["host"]]=row
    return dict(status="NATIVE_FACADE_PROJECTION_ONLY_NO_ACCESS_OR_DRAINAGE_APPROVAL",
                counts=dict(totals),total_native_piece_instances=len(samples),hosts=witnesses,
                K5_10_high_eaves_only_count=len(high_only),
                K5_10_min_native_ground_clearance_m=round(min(high_only),6) if high_only else None)


if __name__=="__main__":
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument("native_footprints",type=Path)
    a.add_argument("--verify",action="store_true")
    v=a.parse_args()
    result=json.dumps(audit(v.native_footprints),indent=2)+"\n"
    if v.verify and REPORT.read_text()!=result:
        raise SystemExit("Native footprint evidence changed")
    print(result,end="")
