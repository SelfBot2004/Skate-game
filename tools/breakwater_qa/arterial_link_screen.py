"""Screen current R401/E05/E06/N05 staged links without altering reserved access."""
import argparse
import json
import math
from pathlib import Path

from next_road_spans import (
    ADVISORY, CAP, CLEAR, LAYOUTS, geometry, get, line, point, polygon,
    registered_buffers, site,
)

ROUTES = ("R401", "E05", "E06", "N05")
TARGET = Path("docs/breakwater-docks/qa/arterial-link-screen.json")


def chainage(a,b,step):
    n=max(1,math.ceil((b-a)/step))
    return [a+(b-a)*i/n for i in range(n+1)]


def reservations(plan,traffic,overlay,road):
    values={}
    for record in plan["items"]:
        if record["layer"] in ADVISORY or record["id"]==road:
            continue
        g=site(record)
        if g is not None and not g.IsEmpty():
            values[record["id"]]=g if g.IsValid() else g.MakeValid()
    for r in traffic["physical_crossing_candidates"]:
        for i,p in enumerate(r["ends"]):
            values[f"{r['id']}:{i+1}"]=line(p).Buffer(.50,16)
    for j in traffic["junctions"]:
        values[j["id"]]=point(j["point_xz"]).Buffer(.75,16)
    values.update(registered_buffers(traffic).get(road,{}))
    for x in overlay["ground_stunt_assembly_register"]:
        values[x["id"]+"-native-envelope"]=polygon(x["envelope_polygon_xz"])
        if len(x["access_link_xz"])>1:
            values[x["id"]+"-access"]=line(x["access_link_xz"]).Buffer(.30,16)
    box=[]
    for k,g in values.items():
        if not g.IsValid():
            g=g.MakeValid()
        box.append((k,g,g.GetEnvelope()))
    return box


def layouts(profile,a,b,half,reserves,step):
    """Use interval unions for crossing tests even if the full ribbon folds."""
    screens={}
    for name,(dl,dr) in {"asphalt_only":(0.,0.),**LAYOUTS}.items():
        full=geometry(profile,a,b,half+dl,half+dr,step)
        invalid=[]
        outline=full
        if full is None:
            # A self-intersection in the complete footprint is separately
            # a hard failure; still report the local reservations it crosses.
            for lo,hi in zip(chainage(a,b,1.),chainage(a,b,1.)[1:]):
                g=geometry(profile,lo,hi,half+dl,half+dr,step)
                if g is None:
                    invalid.append([round(lo,6),round(hi,6)])
                    continue
                outline=g if outline is None else outline.Union(g)
        if outline is None:
            raise ValueError("No usable local section for reservation reporting")
        x0,x1,z0,z1=outline.GetEnvelope()
        contacts={}
        for name0,g,(xx0,xx1,zz0,zz1) in reserves:
            if xx1<x0-CLEAR or xx0>x1+CLEAR or zz1<z0-CLEAR or zz0>z1+CLEAR:
                continue
            distance=outline.Distance(g)
            if distance<CLEAR:
                contacts[name0]=dict(clearance_m=round(distance,6),
                                     overlap_m2=round(outline.Intersection(g).GetArea(),6))
        screens[name]=dict(whole_ribbon_is_valid=full is not None,
                           unresolved_local_intervals_s_m=invalid,
                           protected_conflicts=contacts)
    return screens


def analyze(step=.10):
    p=get("Breakwater_Docks_Masterplan_R7_1.json")
    d=get("R74_Road_Staging_Public_Handoff.json")
    t=get("R7_2_Traffic_and_Detail_Register.json")
    o=get("R7_4_Integration_and_Stunt_Register.json")
    profiles={x["id"]:x["stations_m_x_z_y"] for x in
              get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({x["id"]:x["stations_m_x_z_y"] for x in o["terrain_profile_overrides"]})
    output={}
    for r in t["roads"]:
        road=r["road"]
        if road not in ROUTES:
            continue
        spans=sorted(x["s_m"] for x in d.get(road,()))
        held=[(x["from_m"],x["to_m"]) for x in r["sections"] if x["type"]=="hold"]
        reserves=reservations(p,t,o,road)
        links=[]
        for (a0,a),(b,b0) in zip(spans,spans[1:]):
            if b <= a:
                raise ValueError(f"Expected distinct spans for {road}")
            hold_hits=[[x,y] for x,y in held if a0-CAP<y and b0+CAP>x]
            cases=layouts(profiles[road],a,b,r["width_m"]/2,reserves,step)
            geometrically_clear=[k for k,x in cases.items() if x["whole_ribbon_is_valid"]
                                 and not x["protected_conflicts"]]
            links.append(dict(gap_s_m=[a,b],length_m=round(b-a,6),
                              outer_capped_trial_s_m=[a0,b0],
                              chainage_holds_in_trial=hold_hits,layouts=cases,
                              plan_clear_layouts=geometrically_clear,
                              qualifies_for_native_trial=not hold_hits and bool(geometrically_clear)))
        output[road]=dict(current_preview_spans_s_m=spans,links=links,
                          no_existing_pair=len(spans)<2)
    return dict(status="READ_ONLY_ARTERIAL_LINK_GATE",min_clearance_m=CLEAR,
                step_m=step,roads=output,
                limits="Fictional game map; no road, cap, traffic flag, crossing or mileage changed. Reservation areas measure the gap; hold chainages cover the proposed outer fixture including terminal feathers.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    p.add_argument("--step",type=float,default=.10)
    a=p.parse_args()
    if not 0.<a.step<=.10:
        p.error("Choose a positive station step of at most .10 m")
    report=json.dumps(analyze(a.step),indent=2)+"\n"
    if a.verify and TARGET.read_text()!=report:
        raise SystemExit("Arterial link evidence changed")
    print(report,end="")


if __name__=="__main__":
    main()
