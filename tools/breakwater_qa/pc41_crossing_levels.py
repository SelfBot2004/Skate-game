"""Read-only R401/PC41 footway level preflight; all existing access holds remain."""
import argparse
import functools
import json
import math
from pathlib import Path

from arterial_link_screen import chainage, reservations
from next_road_spans import authored_at, geometry, get, line, point

TARGET=Path("docs/breakwater-docks/qa/pc41-crossing-levels.json")
A,B=203.25,220.25
HALF, KERB, WALK, UPSTAND = 3.65,.16,1.80,.12
GRADE=.04
EDGE_BALANCE=.45
START_END_MARGIN=.15
EXPECTED_HOLD=[209.33,213.33]


def easing(t,beta):
    """Unit-area linear-rate taper with continuous slope and short eased ends."""
    t=max(0.,min(t,1.))
    if t<beta:
        return t*t/(2*beta*(1-beta))
    if t>1-beta:
        return 1-(1-t)**2/(2*beta*(1-beta))
    return (t-beta/2)/(1-beta)


def analyze(step=.025):
    t=get("R7_2_Traffic_and_Detail_Register.json")
    p=get("Breakwater_Docks_Masterplan_R7_1.json")
    o=get("R7_4_Integration_and_Stunt_Register.json")
    cross=next(x for x in t["physical_crossing_candidates"] if x["id"]=="PC41")
    survey=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    r=next(x["stations_m_x_z_y"] for x in survey["road_profiles"] if x["id"]=="R401")
    if any(x["id"]=="R401" for x in o["terrain_profile_overrides"]):
        raise ValueError("R401 profile override requires new world-coordinate proof")
    if cross["routes"]!=["K5-03"] or not cross["status"].startswith("hold"):
        raise ValueError("Missing held K5-03 crossing")
    r_reg=next(x for x in t["roads"] if x["road"]=="R401")
    if not any(x["type"]=="hold" and [x["from_m"],x["to_m"]]==EXPECTED_HOLD for x in r_reg["sections"]):
        raise ValueError("Nominal hold changed")
    k=next(x for x in p["items"] if x["id"]=="K5-03")
    if k["width"]!=3.5:
        raise ValueError("Crossing corridor width changed")
    corridor=line(k["points"]).Buffer(k["width"]/2,32)

    @functools.lru_cache(None)
    def axes(s):
        a,_=authored_at(r,s-.12);b,_=authored_at(r,s+.12)
        c,y=authored_at(r,s)
        dx,dz=b[0]-a[0],b[1]-a[1]
        d=math.hypot(dx,dz)
        return c,y,(-dz/d,dx/d)
    def xz(s,u):
        c,_,n=axes(s)
        return tuple(v+u*w for v,w in zip(c,n))

    def raw_survey_y(xz):
        g=survey["grid"]
        x=(xz[0]-g["x_origin"])/g["step"]
        z=(xz[1]-g["z_origin"])/g["step"]
        i,j=math.floor(x),math.floor(z)
        x,z=x-i,z-j
        cells=g["rows_z_cols_x"]
        a,b,c,d=cells[j][i],cells[j][i+1],cells[j+1][i],cells[j+1][i+1]
        return a+(b-a)*x+(c-a)*z if x+z<=1 else d+(c-d)*(1-x)+(b-d)*(1-z)

    # Full-width 3.5m K5 corridor, including oblique east skew, not just the
    # road-centre crossing station or two curb-tip annotations.
    ss=chainage(A,B,step)
    fit={}
    for region,extra in (("footway_and_feather",.65),("hard_footway_only",0.)):
        ws=chainage(HALF,HALF+KERB+WALK+extra,max(step,.04))
        fit[region]={}
        for side in (-1,1):
            # Sample all transverse slices of the corridor. Reserve another
            # 40mm plus round outward by 50mm beyond the witnessed intersection.
            found=[]
            for w in ws:
                cut=line([xz(s,side*w) for s in ss]).Intersection(corridor)
                if cut.IsEmpty():
                    raise ValueError("Unexpected hole through K5-03 crossing ribbon")
                found.extend(s for s in ss if corridor.Intersects(point(xz(s,side*w))))
            if not found:
                raise ValueError("Expected transverse path/road intersection")
            ends=[min(found),max(found)]
            rounded=(math.floor((ends[0]-.04)/.05)*.05,math.ceil((ends[1]+.04)/.05)*.05)
            low=A+START_END_MARGIN;high=B-START_END_MARGIN
            plateau_a, plateau_b=rounded
            if min(plateau_a-low,high-plateau_b)<= 2*EDGE_BALANCE:
                raise ValueError("No taper space between crossing and portal")
            def ground(s,w,profile):
                _,y,_=axes(s)
                base=y-.02*(HALF-.12)+UPSTAND+.015*(w-HALF-KERB)
                if low<=s<plateau_a:
                    l=plateau_a-low;t=(s-low)/l
                    q=(3-2*t)*t*t if profile=="cubic" else easing(t,EDGE_BALANCE/l)
                elif plateau_a<=s<=plateau_b:
                    q=1.
                elif plateau_b<s<=high:
                    l=high-plateau_b;t=(high-s)/l
                    q=(3-2*t)*t*t if profile=="cubic" else easing(t,EDGE_BALANCE/l)
                else:
                    q=0.
                return base-UPSTAND*q
            ext=(HALF+KERB,HALF+KERB+WALK)
            results={}
            for case in ("cubic","bounded_rate"):
                grades=[abs(ground(b,w,case)-ground(a,w,case))/math.dist(xz(a,side*w),xz(b,side*w))
                        for a,b in zip(ss,ss[1:]) for w in ext]
                movement=max(abs(ground(s,w,case)-(axes(s)[1]-.02*(HALF-.12)+UPSTAND+.015*(w-HALF-KERB)))
                             for s in (A,B) for w in ext)
                seam=max(abs(ground(s,ext[0],case)-(axes(s)[1]-.02*(HALF-.12)))
                         for s in ss if plateau_a<=s<=plateau_b)
                results[case]=dict(max_sampled_longitudinal_grade_pct=round(max(grades)*100,6),
                                   shared_asphalt_toe_step_mm=round(seam*1000,6),
                                   profile_delta_at_existing_portals_mm=round(movement*1000,6),
                                   passes_grade=max(grades)<=GRADE)
            side_name="east" if side<0 else "west"
            # Diagnostic only: outside K5 walk toe height from the survey
            # raster. It is not an actual native floor sample or an installed tie.
            outer=HALF+KERB+WALK
            toe=outer+.65
            candidates=[s for s in ss if corridor.Intersects(point(xz(s,side*outer)))]
            worst=max(abs(ground(s,outer,"bounded_rate")-raw_survey_y(xz(s,side*toe))) for s in candidates)
            fit[region][side_name]=dict(raw_survey_feather_mismatch_mm=round(worst*1000,5),
                               raw_survey_tie_length_at_4pct_lower_bound_m=round(worst/GRADE,5),
                               ordinary_650mm_feather_would_meet_K5_game_grade=worst/.65<=GRADE,dense_K5_intersection_s_m=[round(z,6) for z in ends],
                               lowered_plateau_s_m=[round(z,6) for z in rounded],
                               taper_lengths_m=[round(plateau_a-low,6),round(high-plateau_b,6)],
                               profiles=results)
    footprint=geometry(r,A,B,HALF+2.61,HALF+2.61,step)
    if footprint is None:
        raise ValueError("Crossing-local road formation is invalid")
    conflicts={}
    exception={"K5-03","X71-044","PC41:1"}
    for name,g,_ in reservations(p,t,o,"R401"):
        d=footprint.Distance(g)
        if d<.40:
            conflicts[name]=dict(clearance_m=round(d,6),overlap_m2=round(footprint.Intersection(g).GetArea(),6))
    return dict(status="PLAN_ONLY_EXISTING_CROSSING_HOLD_NOT_REMOVED",gap_s_m=[A,B],
                existing_hold_s_m=EXPECTED_HOLD,station_step_m=step,
                fixed_road_asphalt_crown_crossfall_pct=2.0,footway_crossfall_pct=1.5,
                one_footway_transverse_drop_grade_lower_bound_pct=round(100*UPSTAND/WALK,6),
                maximum_game_walk_grade_pct=100*GRADE,approach_profiles=fit,
                local_known_conflicts=conflicts,
                unrelated_conflicts=sorted(conflicts.keys()-exception),
                limits="Only grade and plan feasibility for an isolated K5-03 crossing design. No alignment change, holds removed, road surface emitted, native visibility/swept path, or K5-03 outside tie levels approved.")


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--step",type=float,default=.025)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    text=json.dumps(analyze(a.step),indent=2)+"\n"
    if a.verify and TARGET.read_text()!=text:
        raise SystemExit("PC41 evidence changed")
    print(text,end="")
