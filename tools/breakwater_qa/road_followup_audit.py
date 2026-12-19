#!/usr/bin/env python3
"""Audit follow-up road lengths against both the old ledger and accepted heavy preview."""
import argparse
import json
import math
from collections import defaultdict, Counter
from pathlib import Path
from road_additive_batch import BASE, D, fit, measure, mk_index, nom, runtime_claims, runtime_formation_audit, sub, union
from next_road_spans import ADVISORY, CAP, CLEAR, LAYOUTS, footprint_checks, geometry, get, line, point, polygon, registered_buffers, site

QA=Path("docs/breakwater-docks/qa")
RD=Path("examples/breakwater_r74/road_batch")
LAYOUTS=LAYOUTS|{"maintenance":(.83,.83)}
def manifest_rows():
    paths=sorted(RD.glob("*_spans.json"))
    manifests={x["id"]:x for x in runtime_claims(paths)}
    native=json.loads((QA/"heavy-road-batch-native.json").read_text())
    assert not native["errors"] and native["failure_count"]==0 and not native["terrain_rejections"]
    assert len(manifests)==len(native["spans"])==34 and set(manifests)==set(native["spans"])
    d=defaultdict(list)
    for id,row in native["spans"].items():
        m=manifests[id]
        assert m["road"]==row["road"] and m["hard_s_m"]==[row["from_m"],row["to_m"]]
        d[row["road"]].append([row["from_m"],row["to_m"]])
    assert sum(map(measure,d.values()))==D(native["native_claimed_metres"])==D("584.75")
    return d,list(manifests.values())

def reserve_geometry():
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    common={}
    for r in plan["items"]:
        g=site(r) if r["layer"] not in ADVISORY else None
        if g is not None and not g.IsEmpty():
            common[r["id"]]=g if g.IsValid() else g.MakeValid()
    for r in traffic["junctions"]:
        common[r["id"]]=point(r["point_xz"]).Buffer(.75,16)
    for r in traffic["physical_crossing_candidates"]:
        for j,p in enumerate(r["ends"],1):
            common[f"{r['id']}:{j}"]=line(p).Buffer(.5,16)
    for r in overlay["ground_stunt_assembly_register"]:
        common["R74:"+r["id"]]=polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"])>1:
            common["R74-link:"+r["id"]]=line(r["access_link_xz"]).Buffer(.3,16)
    return common,registered_buffers(traffic),polygon(plan["land_polygon"])

def plan_available(index, natives, min_len):
    common,widened,land=reserve_geometry()
    old_form=[]
    for r in natives:
        road=index[r["road"]]
        a,b=r["hard_s_m"]
        section={"dual":"dual_walk","left":"left_walk","right":"right_walk"}.get(r["section"],r["section"])
        l,z=LAYOUTS[section]
        half=road["width_m"]/2.
        form=geometry(road["profile"],a-CAP,b+CAP,half+l,half+z,.10)
        assert form is not None, r
        old_form.append(("HEAVY:"+r["id"],form))
    windows=[]
    primary_work=[]
    for id,road in index.items():
        reserves=(common|widened.get(id,{})).copy()
        reserves.pop(id,None)
        reserves.update(old_form)
        guards=[(key,g,g.GetEnvelope()) for key,g in reserves.items()]
        # Diagnose the longest design opportunities before end allowances and
        # the full-width tests. These lengths must never count as additions.
        unclipped = sub([(0,road["bound"])],road["holds"]+road["all_prior"])
        for lo,hi in sorted(unclipped,key=lambda e: e[1]-e[0],reverse=True)[:2]:
            if hi-lo<D(22):continue
            m=float(hi-lo)
            n=math.ceil(m/.5)
            half=road["width_m"]*.5
            nearest=Counter()
            all_cause=Counter()
            observed=set()
            for i in range(n):
                a=float(lo)+m*i/n
                b=float(lo)+m*(i+1)/n
                g=geometry(road["profile"],a,b,half+.83,half+.83,.15)
                if g is None:
                    nearest["invalid_curve"]+=m/n
                    continue
                if not land.Contains(g) or g.Distance(land.Boundary())<CLEAR:
                    nearest["land_edge"]+=m/n
                else:
                    hit=footprint_checks(g,guards,CLEAR)
                    if hit:
                        nearest[hit[0][1]]+=m/n
                        for _,id2 in hit:all_cause[id2]+=m/n
                    else:nearest["clear_raw_cells"]+=m/n
                observed.add(i)
            primary_work.append(dict(road=id,raw_s_m=[nom(lo),nom(hi)],raw_m=m,
                main_reserve_ids_nearest_m={k:round(v,3) for k,v in nearest.most_common()},
                major_overlapping_reserve_ids_m={k:round(v,3) for k,v in all_cause.most_common(5)},
                note="0.5m raw cells; no hard extent, neither site relocated nor route released"))
        for x,y in sub([(0,road["bound"])],road["holds"]+road["prior_formation"]):
            a,b=float(x),float(y)
            if b-a<min_len+2*CAP:continue
            n=math.ceil((b-a)/.50)
            pts=[a+(b-a)*i/n for i in range(n+1)]
            for section,(dl,dr) in LAYOUTS.items():
                w=road["width_m"]/2
                start=None
                for j in range(n+1):
                    s=pts[j]
                    g=geometry(road["profile"],s,pts[j+1],w+dl,w+dr,.15) if j<n else None
                    good = g is not None and land.Contains(g) and g.Distance(land.Boundary())>=.40 and not footprint_checks(g,guards,CLEAR)
                    if good:
                        if start is None:start=s
                    elif start is not None:
                        lo,hi=math.ceil((start+CAP)*4)/4,math.floor((s-CAP)*4)/4
                        start=None
                        if hi-lo<min_len:continue
                        full=geometry(road["profile"],lo-CAP,hi+CAP,w+dl,w+dr,.075)
                        if full is None or not land.Contains(full) or full.Distance(land.Boundary())<.40:continue
                        near=footprint_checks(full,guards,4.)
                        if near and near[0][0]<CLEAR:continue
                        windows.append(dict(road=id,hard_s_m=[lo,hi],length_m=hi-lo,layout=section,
                            nearest_m=round(near[0][0],5) if near else None,nearest_id=near[0][1] if near else None,geom=full))
    union_by=defaultdict(list)
    for x in windows:union_by[x["road"]].append(x["hard_s_m"])
    pick=fit(windows)
    authentic_full=fit([x for x in windows if x["layout"]!="maintenance"])
    return dict(raw_variants=len(windows),metres_union=nom(sum(map(measure,union_by.values()))),
                simultaneous_greedy_m=sum(x["length_m"] for x in pick),
                simultaneous_greedy_one_or_more_walk_m=sum(x["length_m"] for x in authentic_full),
                picks=pick,picks_with_walk=authentic_full,
                primary_work=sorted(primary_work,key=lambda r:-r["raw_m"]))

def build(claims,min_len,claims_only=False):
    roads=mk_index()
    heavy,natives=manifest_rows()
    rows=[]
    used=defaultdict(list)
    for id,r in roads.items():
        n=heavy.get(id,[])
        prior=r["previously_built"]
        assert measure(prior+n)==measure(prior)+measure(n),id
        r["all_prior"]=union(prior+n)
        r["prior_formation"]=[(a-D(CAP),b+D(CAP)) for a,b in r["all_prior"]]
        fresh=sub([(0,r["bound"])],r["all_prior"])
        clear=sub(fresh,r["holds"])
        by_yield=sorted(({"s_m":[nom(a),nom(b)],"m":nom(b-a)} for a,b in clear),key=lambda v:-v["m"])
        rows.append(dict(road=id,heavy_preview_m=nom(measure(n)),fresh_m=nom(measure(fresh)),
            still_held_m=nom(measure(fresh)-measure(clear)),outside_hold_m=nom(measure(clear)),largest_unscreened_intervals=by_yield[:3]))
    ids=set()
    accounting=[]
    for x in claims:
        if x["id"] in ids:raise ValueError("Duplicate span ID "+x["id"])
        ids.add(x["id"])
        r=roads[x["road"]]
        a,b=map(D,x["hard_s_m"])
        if not (0<=a<b<=r["bound"]):raise ValueError("Out of survey "+x["id"])
        new=sub([(a,b)],r["all_prior"])
        valid=sub(new,r["holds"])
        unique=sub(valid,used[x["road"]])
        used[x["road"]]+=unique
        accounting.append(dict(id=x["id"],road=x["road"],section=x["section"],hard_s_m=x["hard_s_m"],
            gross_m=nom(b-a),overlap_prior_m=nom(b-a-measure(new)),
            overlap_holds_m=nom(measure(new)-measure(valid)),overlap_peers_m=nom(measure(valid)-measure(unique)),
            added_nonheld_m=nom(measure(unique))))
    measured=dict(survey=3833.007,old_public=1174.65,older_opt_in=40.50,heavy_new_preview=584.75,
        old_union=1799.90,still_not_built=round(sum(x["fresh_m"] for x in rows),3),
        registered_holds=round(sum(x["still_held_m"] for x in rows),3),
        unbuilt_outside_holds=round(sum(x["outside_hold_m"] for x in rows),3),
        claimed_new_nonheld=nom(sum(map(measure,used.values()))))
    # Reuse the independent low-level pair and formation checks, with
    # all actual heavy native manifests also present as protected peers.
    claim_fit=runtime_formation_audit(roads,natives+claims) if claims else {}
    claim_ids={x["id"] for x in claims}
    if claim_fit:
        claim_fit["pair_issues"]=[x for x in claim_fit["pair_issues"] if set(x["pair"])&claim_ids]
        claim_fit["station_issues"]=[x for x in claim_fit["station_issues"] if x["id"] in claim_ids]
    return dict(baseline="db03c3a5f3525e0abd6bfebda720a23ceafc2053",scope="plan only: no routes, colliders or approvals",
        accounting=measured,minimum_independent_hard_span_m=min_len,by_road=rows,
        secondary_screen=None if claims_only else plan_available(roads,natives,min_len),claims=accounting,
        claim_formation_check=claim_fit,
        limits=["Further plan variants must not cut the 34 latest preview or its 1.25m feathers, even on another road.",
                "Raw outside-hold length is unfit for counting. Neutral 0.4m clearance and land edge, fully independent closed widths only.",
                "Second screen does not include imported building solids beyond their surveyed reservations, traffic and actual native cuts or rider tests."])

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--minimum-hard-m",type=float,default=8.)
    p.add_argument("--runtime-manifest",action="append",default=[],type=Path)
    p.add_argument("--claims-only",action="store_true")
    a=p.parse_args()
    print(json.dumps(build(runtime_claims(a.runtime_manifest),a.minimum_hard_m,a.claims_only),indent=2))
