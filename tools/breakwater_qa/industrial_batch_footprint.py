"""Exact R401/R402 manifest screen: protected corridors, old formations and Pass4 props."""
import argparse
import json
import math
import re
from pathlib import Path
from j17_preflight import project
from next_road_spans import ADVISORY, CAP, CLEAR, LAYOUTS, authored_at, geometry, get, line, point, polygon, rect, registered_buffers, site

MANIFEST = Path("examples/breakwater_r74/road_batch/industrial_spans.json")
QA = Path("docs/breakwater-docks/qa")
OUTPUT = QA / "industrial-batch-footprints.json"
TRAFFIC = "R7_2_Traffic_and_Detail_Register.json"
PASS4 = "R7_4_Integration_and_Stunt_Register.json"
AIR = .05
CAP_INSET = .16
# Existing barrier family DEPTH is .18; increasing this to .20 in audit
# gives a slightly conservative plan envelope at the .16m inset.
DEPTH = .20


def cap(road, s, left, right):
    p, _ = authored_at(road,s)
    x, _ = authored_at(road,s-.12)
    y, _ = authored_at(road,s+.12)
    d = math.dist(x,y)
    u = ((x[1]-y[1])/d,(y[0]-x[0])/d)
    t = (u[1],-u[0])
    return polygon([(p[0]+u[0]*a+t[0]*b,p[1]+u[1]*a+t[1]*b)
                    for a,b in [(-right-AIR,-DEPTH/2),(left+AIR,-DEPTH/2),
                                (left+AIR,DEPTH/2),(-right-AIR,DEPTH/2)]])


def pass4_props(plan):
    def data(name): return json.loads((QA / name).read_text())
    output={}
    for k,q in data("arrival-pause-pockets.json")["native"]["placements"].items():
        output[f"Pass4Arrival/{k}"]=rect(q["bounds_xz"])
    for k,(a,b) in data("marine-repair-terrace.json")["native"]["native_bounds"].items():
        output[f"Pass4MarineRepair/{k}"]=rect([a[0],a[2],b[0],b[2]])
    output["Pass4Quarter/H01Trial"]=rect(data("h01-quarter-trial-footprint.json")["trial_xz_m"])
    # All native rail groups sit inside this plan parcel. Screening the
    # whole retained yard is a stronger guarantee than center-only points.
    output["Pass4Rail/Y41"]=site(plan["Y41"])
    # Full 1.5m forecourt/riser envelopes about authored B26 supports,
    # larger than its .56m max embedded base and any isolated prop arm.
    b26=Path("examples/breakwater_r74/plant_b26/b26_isolated_electrical.gd")
    rows=re.findall(r'\["(\w+)",Vector2\((-?[\d.]+),(-?[\d.]+)\),Vector2',b26.read_text())
    if len(rows)!=3:
        raise ValueError("Three B26 conservative native envelope witnesses required")
    for k,x,z in rows:
        x,z=float(x),float(z)
        output[f"Pass4Pump/{k}"]=rect([x-1.5,z-1.5,x+1.5,z+1.5])
    return output


def analyze(spans):
    traffic=get(TRAFFIC)
    plan={x["id"]:x for x in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]}
    overlay=get(PASS4)
    profiles={q["id"]:q["stations_m_x_z_y"] for q in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({q["id"]:q["stations_m_x_z_y"] for q in overlay["terrain_profile_overrides"]})
    ledger=get("R74_Road_Staging_Public_Handoff.json")
    roads={q["road"]:q for q in traffic["roads"]}
    reservations={}
    for k,q in plan.items():
        g=None if q["layer"] in ADVISORY else site(q)
        if g is not None and not g.IsEmpty():
            reservations[k]=g if g.IsValid() else g.MakeValid()
    for q in traffic["junctions"]:
        reservations[q["id"]]=point(q["point_xz"]).Buffer(.75,24)
    for q in traffic["physical_crossing_candidates"]:
        for i,ends in enumerate(q["ends"]):
            reservations[f'{q["id"]}:{i+1}']=line(ends).Buffer(.50,24)
    for q in overlay["ground_stunt_assembly_register"]:
        reservations["R74:"+q["id"]]=polygon(q["envelope_polygon_xz"])
        reservations["R74-link:"+q["id"]]=line(q["access_link_xz"]).Buffer(.30,24)
    props=pass4_props(plan)
    reservations.update(props)
    buffers=registered_buffers(traffic)
    old={}
    for rid in ("R401","R402"):
        half=roads[rid]["width_m"]*.5
        for i,q in enumerate(ledger.get(rid,[])):
            lo,hi=q["s_m"]
            if any(q2["road"]==rid and [q2["start_m"],q2["end_m"]]==[lo,hi] for q2 in spans):
                continue
            # Independent public R401 stages are all dual-sided.
            old[f"staged:{rid}:{i+1}"]=geometry(profiles[rid],lo-CAP,hi+CAP,half+2.61,half+2.61,.05)
    road_proposals={}
    total={}
    for q in spans:
        rid,lo,hi,section=q["road"],q["start_m"],q["end_m"],q["section"]
        assert rid in ("R401","R402") and lo<hi and q["id"] not in road_proposals
        if any(lo-CAP<x["to_m"] and hi+CAP>x["from_m"] for x in roads[rid]["sections"] if x["type"]=="hold"):
            raise ValueError(f'{q["id"]}: enters marking hold')
        if not any(x["type"]!="hold" and lo-CAP>=x["from_m"] and hi+CAP<=x["to_m"] for x in roads[rid]["sections"]):
            raise ValueError(f'{q["id"]}: does not stay in one surveyed non-hold section')
        half=roads[rid]["width_m"]*.5
        left,right=(half+x for x in LAYOUTS["dual_walk" if section=="dual" else section+"_walk"])
        route=profiles[rid]
        full=geometry(route,lo-CAP,hi+CAP,left,right,.05)
        if full is None:
            raise ValueError(f'{q["id"]}: folded or incomplete formation')
        caps=[full.Union(cap(route,s,left,right)) for s in (lo+CAP_INSET,hi-CAP_INSET)]
        complete=caps[0].Union(caps[1])
        roadsig={**reservations,**buffers.get(rid,{}),**old}
        roadsig.pop(rid,None)
        margins=sorted((complete.Distance(v),k) for k,v in roadsig.items())
        if margins[0][0]<CLEAR:
            raise ValueError(f'{q["id"]}: {margins[:8]}')
        metric=lambda keys: {name:round(d,5) for d,name in list(keys)[:6]}
        road_proposals[q["id"]]=(complete,{
            "road":rid,"hard_m":[lo,hi],"hard_length_m":hi-lo,"section":section,
            "formation_m":[lo-CAP,hi+CAP],"formation_area_m2":round(full.GetArea(),6),
            "road_width_m":half*2.,"formation_widths_m":{"left":left,"right":right},
            "nearest_plan_or_prior_m":metric(margins),
            "nearest_applicable_hold_buffer_m":metric((d,k) for d,k in margins if k in buffers.get(rid,{})),
            "nearest_pass4_props_m":metric((d,k) for d,k in margins if k in props),
        })
        total[rid]=total.get(rid,0.)+hi-lo
    for k,(g,out) in road_proposals.items():
        ds=sorted((g.Distance(v[0]),i) for i,v in road_proposals.items() if i!=k)
        if ds[0][0]<CLEAR:
            raise ValueError(f"{k}: clashes with new strips {ds[0]}")
        out["nearest_new_batch_strip_m"]={ds[0][1]:round(ds[0][0],5)}
    j22 = next(q for q in traffic["junctions"] if q["id"]=="J22")
    approach = {"R401":"R401J22Approach","R402":"R402Middle"}
    j22_access={}
    for rid,k in approach.items():
        profile=profiles[rid]
        dev,s,y=project(profile,j22["point_xz"])
        footprint,row=road_proposals[k]
        near = min(row["formation_m"], key=lambda edge:abs(edge-s))
        j22_access[rid]={
            "projected_station_m":round(s,5),"centreline_offset_m":round(dev,5),
            "survey_centre_height_m":round(y,5),
            "nearest_new_formation_station_m":near,
            "unmeshed_chainage_to_projected_junction_m":round(abs(s-near),5),
            "distance_to_8m_junction_disk_m":round(footprint.Distance(buffers[rid]["J22"]),5),
        }
    return dict(status="INDUSTRIAL_PLAN_CLEARANCE_ONLY_ALL_JUNCTIONS_AND_CROSSINGS_HELD",
                clearance_m=CLEAR, sample_step_m=.05, plan_and_pass4_guards=len(reservations),
                pass4_guards=len(props), surveyed_length_m={k:roads[k]["length_m"] for k in total},
                old_staged_spans=len(old), new_one_owner_proposal_m=total, new_unique_m=sum(total.values()),
                j22_preflight={"status":"HELD_NO_SHARED_PAVEMENT_OR_LEVEL_BLEND", "approaches":j22_access,
                               "note":"Neither new formation releases J22. Separate shared profile, protected W401/W404 and service-vehicle turning geometry still need design and native tests."},
                spans={k:v[1] for k,v in road_proposals.items()},
                limitations="Plan/cap footprint clearance including 1.25m feathers, Pass4 bounds and old staged reservations; not native collider, rider, junction, crossing, highway, drainage or device approval.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    args=p.parse_args()
    report=json.dumps(analyze(json.loads(MANIFEST.read_text())["spans"]),indent=2)+"\n"
    if args.verify and OUTPUT.read_text()!=report:
        raise SystemExit("Industrial span audit differs")
    print(report,end="")

if __name__=="__main__":
    main()
