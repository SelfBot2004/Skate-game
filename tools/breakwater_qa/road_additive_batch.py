#!/usr/bin/env python3
"""Interval accounting and simultaneous plan screen, not native/ride approval."""
import argparse
import json
from collections import Counter, defaultdict
from decimal import Decimal, ROUND_FLOOR, ROUND_CEILING
from pathlib import Path

from next_road_spans import ADVISORY, CAP, CLEAR, footprint_checks, geometry, get, line, point, polygon, registered_buffers, site

BASE = {
    "N01": [(102.25, 107.5), (129.25, 136.5), (162, 167.75)],
    "E02": [(79, 96)],
    "N08": [(42.25, 47.5)],
}
SHORTLIST = Path("docs/breakwater-docks/qa/next-road-spans.json")
D = lambda x: Decimal(str(x))

def union(spans):
    out = []
    for a, b in sorted((D(a), D(b)) for a,b in spans):
        if a>=b:
            raise ValueError(f"empty/backward span {a}, {b}")
        if out and a<=out[-1][1]:
            out[-1][1]=max(b,out[-1][1])
        else:
            out.append([a,b])
    return out

def sub(spans, cut):
    blocks=union(cut)
    out=[]
    for a,b in union(spans):
        for lo,hi in blocks:
            if hi<=a: continue
            if lo>=b: break
            if lo>a: out.append([a,lo])
            a=max(a,hi)
            if a>=b:break
        if a<b:out.append([a,b])
    return out

def measure(spans):
    return sum((b-a for a,b in union(spans)),D(0))

def nom(x):
    return float(round(x,6))

def mk_index():
    roads = {r["road"]:r for r in get("R7_2_Traffic_and_Detail_Register.json")["roads"]}
    published = get("R74_Road_Staging_Public_Handoff.json")
    profiles = {r["id"]:r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({r["id"]:r["stations_m_x_z_y"] for r in get("R7_4_Integration_and_Stunt_Register.json")["terrain_profile_overrides"]})
    idx={}
    for id,r in roads.items():
        stages=[x["s_m"] for x in published.get(id,[])]
        if sum((D(b)-D(a) for a,b in stages),D(0))!=measure(stages):
            raise ValueError(f"published overlapping input {id}")
        holds=[(x["from_m"],x["to_m"]) for x in r["sections"] if x["type"]=="hold"]
        bound=min(D(r["length_m"]),D(profiles[id][-1][0]))
        out = dict(stages=stages, previously_built=union(stages+BASE.get(id,[])), holds=holds, bound=bound,
                   survey=D(r["length_m"]), profile=profiles[id], width_m=r["width_m"])
        idx[id]=out
    return idx

def shortlist(idx):
    raw=json.loads(SHORTLIST.read_text())["candidate_windows"]
    factors={"dual_walk":(2.61,2.61),"left_walk":(2.61,.83),"right_walk":(.83,2.61)}
    rows=[]
    for r in raw:
        id=r["road"]
        b=idx[id]
        cuts = [[D(lo)-D(CAP),D(hi)+D(CAP)] for lo,hi in BASE.get(id,[])]
        for a,z in sub([r["hard_s_m"]],cuts):
            # Prior trial lies against its already-built outer caps; this
            # trim is a support allowance, not a new surface or a count.
            a=(a*4).to_integral_value(rounding=ROUND_CEILING)/4
            z=(z*4).to_integral_value(rounding=ROUND_FLOOR)/4
            if z-a<D(8):continue
            extra=factors[r["layout"]]
            p = geometry(b["profile"], float(a)-CAP,float(z)+CAP,b["width_m"]/2+extra[0],b["width_m"]/2+extra[1],.10)
            if p is None: continue
            rows.append(dict(road=id,hard_s_m=[nom(a),nom(z)],layout=r["layout"],length_m=nom(z-a),near_reserves=r["near_reserves"],geom=p))
    return rows

def fit(rows):
    picked=[]
    for v in sorted(rows,key=lambda r:(-r["length_m"],r["layout"]!="dual_walk",r["road"],r["hard_s_m"])):
        if any(v["geom"].Distance(q["geom"])<CLEAR for q in picked):continue
        picked.append(v)
    return [{k:x for k,x in y.items() if k!="geom"} for y in picked]

def load_claims(path):
    """Claim rows [{road, hard_s_m:[a,b], evidence, id}] are proposals only."""
    return json.loads(path.read_text()) if path else []

def runtime_formation_audit(idx, claims):
    factors={"dual":(2.61,2.61),"left":(2.61,.83),"right":(.83,2.61),"maintenance":(.83,.83)}
    footprints=[]
    issues=[]
    for r in claims:
        if "section" not in r:continue
        id=r["id"]
        road=idx[r["road"]]
        a,b=map(D,r["hard_s_m"])
        lo,hi=a-D(CAP),b+D(CAP)
        section=r["section"]
        if section not in factors or not 0<=lo<hi<=road["bound"]:
            issues.append(dict(id=id,reason="invalid section or formation exceeds authored extent"))
            continue
        reserved=[(x-D(CAP),y+D(CAP)) for x,y in union(road["stages"]+BASE.get(r["road"],[]))]
        overlaps_prior=measure([(lo,hi)])-measure(sub([(lo,hi)],reserved))
        overlaps_hold=measure([(lo,hi)])-measure(sub([(lo,hi)],road["holds"]))
        if overlaps_prior>0 or overlaps_hold>0:
            issues.append(dict(id=id,reason="formation intersects prior or holds",prior_m=nom(overlaps_prior),hold_m=nom(overlaps_hold)))
        extra_l,extra_r=factors[section]
        half=road["width_m"]/2
        shape=geometry(road["profile"],float(lo),float(hi),half+extra_l,half+extra_r,.075)
        if shape is None:
            issues.append(dict(id=id,reason="formation polygon invalid"))
            continue
        footprints.append([id,shape])
    closest=float("inf")
    closest_pair=[]
    pair_issues=[]
    for i,(id,g) in enumerate(footprints):
        for peer,h in footprints[:i]:
            dist=g.Distance(h)
            if dist<closest:
                closest=dist
                closest_pair=[peer,id]
            if dist<CLEAR:
                pair_issues.append(dict(pair=[peer,id],clearance_m=round(dist,6),
                    intersects=g.Intersects(h)))
    return dict(runtime_candidates=len(footprints),station_issues=issues,pair_issues=pair_issues,
            narrowest_pair=closest_pair,narrowest_pair_m=round(closest,6) if closest<float("inf") else None,
            note="Source QA only; it does not replace curve-native ray, sweeps or clearance tests.")

def runtime_claims(paths):
    claims=[]
    for path in paths:
        for x in json.loads(path.read_text())["spans"]:
            claims.append(dict(id=x["id"],road=x["road"],hard_s_m=[x["start_m"],x["end_m"]],
                               section=x["section"],evidence=path.name))
    return claims

def hard_only_screen(idx):
    """Loss attribution against an intentionally tight kerbs-only footprint."""
    import math
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    items={}
    categories={}
    for r in plan["items"]:
        g=site(r) if r["layer"] not in ADVISORY else None
        if g is not None and not g.IsEmpty():
            items[r["id"]]=g if g.IsValid() else g.MakeValid()
            categories[r["id"]]=r["layer"]
    for r in traffic["junctions"]:
        id=r["id"]
        items[id]=point(r["point_xz"]).Buffer(.75,16)
        categories[id]="junction"
    for r in traffic["physical_crossing_candidates"]:
        for j,pts in enumerate(r["ends"],1):
            id=f"{r['id']}:{j}"
            items[id]=line(pts).Buffer(.5,16)
            categories[id]="crossing"
    for r in overlay["ground_stunt_assembly_register"]:
        id="R74:"+r["id"]
        items[id]=polygon(r["envelope_polygon_xz"])
        categories[id]="stunt"
        if len(r["access_link_xz"])>1:
            id="R74-link:"+r["id"]
            items[id]=line(r["access_link_xz"]).Buffer(.3,16)
            categories[id]="stunt_access"
    widened=registered_buffers(traffic)
    candidates=[]
    any_block_m=Counter()
    primary_block_m=Counter()
    by_road={}
    for id,b in idx.items():
        scopes=items | widened.get(id,{})
        guards=[(k,g,g.GetEnvelope()) for k,g in scopes.items() if k!=id]
        h=b["width_m"]/2+.16
        open_m=0.
        road_cats=Counter()
        for a,z in sub([(0,b["bound"])],b["holds"]+b["previously_built"]):
            # Equal cells preserve total length exactly (float error only).
            n=math.ceil(float(z-a)/.5)
            dx=float(z-a)/n
            start=None
            for j in range(n+1):
                u=float(a)+j*dx
                g=geometry(b["profile"],u,u+dx,h,h,.17) if j<n else None
                collision=footprint_checks(g,guards,CLEAR) if g is not None else [(0.,"INVALID")]
                if not collision:
                    open_m+=dx
                    if start is None:start=u
                else:
                    if j<n:
                        cats={categories.get(k, "invalid_curve") for d,k in collision}
                        for c in cats: any_block_m[c]+=dx
                        primary=categories.get(collision[0][1],"invalid_curve")
                        primary_block_m[primary]+=dx
                        road_cats[primary]+=dx
                    if start is None:continue
                    lo,hi=math.ceil((start+CAP)*4)/4,math.floor((u-CAP)*4)/4
                    start=None
                    if hi-lo<8:continue
                    formation=geometry(b["profile"],lo-CAP,hi+CAP,h,h,.10)
                    if formation is None or footprint_checks(formation,guards,CLEAR):continue
                    candidates.append(dict(road=id,hard_s_m=[lo,hi],length_m=hi-lo,layout="kerb_only",geom=formation))
        by_road[id]={"open_raw_cells_m":round(open_m,3),"nearest_blockers_m":{k:round(v,3) for k,v in road_cats.items()}}
    greedy=fit(candidates)
    return dict(status="EXPLORATORY_FULL_ASPHALT_PLUS_KERBS_NO_SIDEWALKS_OR_FEATHER_WIDTH",
        raw_clear_cells_m=round(sum(x["open_raw_cells_m"] for x in by_road.values()),3),
        valid_length_m=sum(x["length_m"] for x in candidates),
        simultaneous_greedy_m=sum(x["length_m"] for x in greedy),
        simultaneously_selected=greedy,
        nearest_blocker_m={k:round(v,3) for k,v in primary_block_m.most_common()},
        overlapping_blocker_m_by_class={k:round(v,3) for k,v in any_block_m.most_common()},by_road=by_road,
        limits="No edge feathers, sidewalks, or support. Class counts can overlap; nearest uses a deterministic distance/ID tie break, not the only obstruction. This lane is not a substitute for required accessible pathways or for collision and soil/retaining witnesses.")


def build(claims):
    idx=mk_index()
    windows=shortlist(idx)
    pick=fit(windows)
    dual=fit([x for x in windows if x["layout"]=="dual_walk"])
    by_id=defaultdict(list)
    claimed=defaultdict(list)
    for x in windows:by_id[x["road"]].append(x["hard_s_m"])
    seen=set()
    tally=[]
    for i,r in enumerate(claims):
        id=r["road"]
        rid=r.get("id",i)
        if rid in seen:raise ValueError(f"repeated claim ID: {rid}")
        seen.add(rid)
        b=idx[id]
        a,z=map(D,r["hard_s_m"])
        if not (0<=a<z<=b["bound"]):raise ValueError(f"{id} claim beyond authored length: {a}, {z}")
        raw=[(a,z)]
        fresh=sub(raw,b["previously_built"])
        fresh_clear=sub(fresh,b["holds"])
        unique=sub(fresh_clear,claimed[id])
        claimed[id]+=unique
        tally.append(dict(id=rid,road=id,hard_s_m=[nom(a),nom(z)],gross_m=nom(z-a),
            prior_overlap_m=nom(z-a-measure(fresh)),new_hold_overlap_m=nom(measure(fresh)-measure(fresh_clear)),
            duplicate_with_batch_m=nom(measure(fresh_clear)-measure(unique)),additive_non_hold_m=nom(measure(unique)),
            claim_evidence=r.get("evidence"), accepted_intervals_m=[[nom(lo),nom(hi)] for lo,hi in unique]))
    summary=[]
    for id,b in idx.items():
        fresh=sub([(0,b['bound'])],b["previously_built"])
        not_hold=sub(fresh,b["holds"])
        summary.append(dict(road=id,survey_m=nom(b["survey"]),authored_m=nom(b["bound"]),
            published_m=nom(measure(b["stages"])),source_prior_only_m=nom(measure(b["previously_built"])-measure(b["stages"])),
            uncovered_on_authored_chainage_m=nom(measure(fresh)),registered_hold_only_m=nom(measure(fresh)-measure(not_hold)),
            outside_register_holds_m=nom(measure(not_hold)),screened_union_upper_m=nom(measure(by_id[id])),
            simultaneous_greedy_m=sum(x["length_m"] for x in pick if x["road"]==id)))
    sum_keys=[k for k in summary[0] if k!="road"]
    totals={k:round(sum(x[k] for x in summary),6) for k in sum_keys}
    totals.update(simultaneous_dual_walk_greedy_m=sum(x["length_m"] for x in dual),
                  uncovered_unscreened_non_hold_m=round(totals["outside_register_holds_m"]-totals["screened_union_upper_m"],6),
                  measured_batch_non_hold_m=nom(sum(map(measure,claimed.values()))))
    return dict(baseline="878823ceab9433ffe5699bc785542c2a4f8f0a7d",
        status="PLAN_ONLY_EXCLUDING_PUBLISHED_AND_PREEXISTING_TRIALS",totals=totals,
        prior_additional_trial_spans_m=BASE,by_road=summary,
        independent_candidates=len(windows),simultaneous_greedy_candidates=pick,
        exploratory_kerb_only=hard_only_screen(idx),
        runtime_formation_readiness=runtime_formation_audit(idx,claims),
        largest_dual_walk_greedy_candidates=dual,claim_accounting=tally,
        limits=["Station metres: never count formation collars, existing resurfacing, lane widths or mutually exclusive cross-sections.",
            "Screened union is an optimistic plan ceiling within the existing shortlist only; not a whole-plan feasibility bound after clearance redesign.",
            "Greedy packing is a concrete nonoverlap plan set with conservative formation clearances, not a mathematical maximum.",
            "Register hold overlap is independent of nearby-plan clearance. Claim accounting does not qualify meshes or permit openings.",
            "No native surface, stock rider or public connectivity is inferred from this output."])

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--claim-manifest",type=Path)
    ap.add_argument("--runtime-manifest",action="append",default=[],type=Path)
    a=ap.parse_args()
    print(json.dumps(build(load_claims(a.claim_manifest)+runtime_claims(a.runtime_manifest)),indent=2))
