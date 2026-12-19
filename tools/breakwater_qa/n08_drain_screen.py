"""Read-only game-map local grade screen, not a fluid or wheel simulation."""
import argparse
import json
import math
from collections import Counter
from functools import lru_cache
from pathlib import Path

from n08_detour_levels import ASPHALT_HALF, authored_at, axes, get, polygon, shift
from n08_gap_screen import normal
from n08_detour_levels import parse_log

OUT = Path("docs/breakwater-docks/qa/n08-drain-screen.json")
STATION = 45.004
HALF_LENGTH = 1.25
BAND = .95
DEPTH = .012
GRADE = .06
INLET_HALF = (.15,.10)


def setup():
    section = axes()
    assets = {x["id"]:x for x in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]}
    dis = assets["D-N08-02"]["point"]
    base = section[0]
    p,n = base(STATION),normal(base,STATION)
    inset = ASPHALT_HALF - sum((a-b)*u for a,b,u in zip(dis,p,n))
    pos = shift(base,STATION,ASPHALT_HALF-inset)
    if math.dist(dis,pos) > .002 or abs(inset-.25) > .002:
        raise ValueError("Drain anchor or survey alignment changed")
    return section[0],section[2],dis,inset


def height(case,x,w,edge):
    # x along chainage; w is inward from the east asphalt edge. The
    # grade delta is zero on every outside edge and at the original kerb toe.
    y = edge(x) + .02*w
    if abs(x)>=HALF_LENGTH or not 0.<w<BAND or case=="stock":
        return y
    gain = (1.+math.cos(math.pi*x/HALF_LENGTH))/2
    if case=="bowl":
        cross = math.sin(math.pi*w/BAND)**2
    elif w<=.25:
        cross = w/.25
    else:
        cross = (1.+math.cos(math.pi*(w-.25)/(BAND-.25)))/2
    return y-DEPTH*gain*cross


def analyze(case,step,edge):
    count = round(2/step)
    width = round(1.4/step)
    @lru_cache(None)
    def y(p):
        return height(case,p[0]*step,p[1]*step,edge)
    def grade(p,q):
        return (y(p)-y(q))/(step*math.dist(p,q))
    directions = [(i,j) for i in (-1,0,1) for j in (-1,0,1) if (i,j)!=(0,0)]
    @lru_cache(None)
    def downstream(p):
        i,j = p
        if abs(i*step)<=INLET_HALF[0]+1e-9 and abs(j*step-.25)<=INLET_HALF[1]+1e-9:
            return "inlet"
        if abs(i)==count or j==width:
            return "exits_screen"
        neighbours = [(i+u,j+v) for u,v in directions if 0<=j+v<=width]
        best = max(neighbours,key=lambda q:grade(p,q))
        if grade(p,best)<=1e-9:
            return "strands_before_inlet"
        return downstream(best)
    # Evaluate every local row; also hard-gate the actual kerb-to-inlet
    # feed immediately upstream, not an unfair entire-road inlet catchment.
    local = [(i,j) for i in range(-count+1,count) for j in range(width)
             if abs(i*step)<=HALF_LENGTH and j*step<=BAND]
    approach = [(i,0) for i in range(-count+1,count) if -.55-1e-9<=i*step<=-.20+1e-9]
    near = [(i,j) for i,j in local if abs(i*step)<=.55+1e-9 and j*step<=.45+1e-9]
    max_grade = 0.
    max_delta = 0.
    for i in range(-count,count):
        for j in range(width):
            a,b,c,d=(i,j),(i+1,j),(i,j+1),(i+1,j+1)
            for ox,ex,ez in ((a,b,c),(d,c,b)):
                max_grade=max(max_grade, math.hypot(grade(ox,ex),grade(ox,ez)))
            x,w = i*step,j*step
            if abs(x)>=HALF_LENGTH or w==0. or w>=BAND:
                max_delta=max(max_delta,abs(y(a)-height("stock",x,w,edge)))
    c_local,c_feed,c_near=[dict(sorted(Counter(downstream(p) for p in pts).items())) for pts in (local,approach,near)]
    return dict(step_m=step,max_sampled_triangle_grade_pct=round(max_grade*100,6),
                max_edge_or_exterior_height_change_mm=round(max_delta*1000,6),local=c_local,
                target_kerb_feed=c_feed,near_inlet=c_near,
                passes=max_grade<=GRADE and max_delta<1e-9
                and c_feed.get("inlet",0)==len(approach) and c_local.get("strands_before_inlet",0)==0)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--probes",action="store_true")
    p.add_argument("--log",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    base,profile,anchor,inset=setup()
    stations=[STATION-HALF_LENGTH,STATION,STATION+HALF_LENGTH]
    if a.probes:
        print(json.dumps({"base":[anchor]+[shift(base,s,ASPHALT_HALF) for s in stations],
        "lower":[shift(base,42.0,ASPHALT_HALF-.25)],"south":[shift(base,48.,ASPHALT_HALF-.25)]}))
        return
    if not a.log:
        p.error("--log is required")
    r=parse_log(a.log)
    if (any(r[k]["macro_owners"]!=1 for k in r)
            or len(r["base"]["samples"])!=4
            or any(x[1]!="MacroFormationCollision" for x in r["base"]["samples"])
            or not all(len(r[k]["caps"])==2 and "Carriageway" in r[k]["samples"][0][0] for k in ("lower","south"))):
        raise ValueError("Unexpected native substrate, pavement or cap control")
    outer=[]
    inner=[]
    for i in range(101):
        s=stations[0]+(stations[-1]-stations[0])*i/100
        outer.append(shift(base,s,ASPHALT_HALF))
        inner.append(shift(base,s,ASPHALT_HALF-BAND))
    patch=polygon(outer+inner[::-1])
    caps={f"{k}:{n}":round(patch.Distance(polygon(poly)),6)
          for k in ("lower","south") for n,poly in r[k]["caps"].items()}
    if min(caps.values()) < .40:
        raise ValueError("Drain footprint violates the existing cap separation gate")
    @lru_cache(None)
    def edge(x):
        return authored_at(profile,STATION+x)[1]-.02*(ASPHALT_HALF-.12)
    trials={k:[analyze(k,h,edge) for h in (.025,.0125)]
            for k in ("stock","bowl","edge_feed")}
    if any(x["passes"] for k in ("stock","bowl") for x in trials[k]):
        raise ValueError("Negative control unexpectedly passes")
    result=dict(status="DESIGN_ONLY_NO_DRAIN_OR_ROAD_SCENE_CHANGED",anchor_xz=anchor,
                station_s=STATION,inset_from_east_edge_m=round(inset,6),
                raw_terrain_minus_nominal_edge_mm=round((r["base"]["samples"][0][2]-edge(0))*1000,6),
                grate_top_at_centre_relative_to_stock_mm=round((height("edge_feed",0,.25,edge)-height("stock",0,.25,edge))*1000,6),
                grate_half_extents_m=INLET_HALF,patch_half_length_m=HALF_LENGTH,patch_inward_extent_m=BAND,
                actual_cap_clearances_m=caps,trials=trials,
                limits="Discrete downhill search over designed levels, not fluid simulation, installed grate, approved cut or rider clearance. A drain only claims its immediate target feed.")
    data=json.dumps(result,indent=2)+"\n"
    if a.verify and OUT.read_text()!=data:
        raise SystemExit("N08 drain evidence changed")
    print(data,end="")


if __name__=="__main__":
    main()
