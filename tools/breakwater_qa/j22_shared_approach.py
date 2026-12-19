"""Survey-only J22 decision gate. Never converts a reservation to pavement."""
import argparse
import itertools
import json
import math
from pathlib import Path

from j17_preflight import authored_at, get, project
from j17_turn_screen import CLEAR as VEHICLE_CLEAR, STEP, VEHICLES, add, dot, left, poses, unit
from j19_mini_preflight import box, union
from junction_crossing_dependencies import plan_shapes
from next_road_spans import geometry, line, registered_buffers

TARGET = Path("docs/breakwater-docks/qa/j22-shared-approach.json")
PORTALS = {"south":("R401",98.75,1,3.65,"proposed industrial batch"),
           "north":("R401",123.75,-1,3.65,"existing southern end of R401LongClosed"),
           "west":("R402",19.25,-1,3.50,"proposed industrial batch")}


def crown(u):
    a=abs(u)
    return .02*(a*a/.48 if a<.24 else a-.12)


def profile_y(center,u,half):
    a=abs(u)
    edge=center-crown(half)
    if a<=half:return center-crown(u)
    if a<=half+.029:return edge+.12*(a-half)/.029
    if a<=half+.16:return edge+.12
    return edge+.12+(a-half-.16)*.015


def profile_frame(rows,s):
    p,y=authored_at(rows,s)
    u=unit(add(authored_at(rows,s+.12)[0],authored_at(rows,s-.12)[0],-1))
    return p,y,u,left(u)


def point_on(rows,s,u):
    p,y,axis,n=profile_frame(rows,s)
    return add(p,n,u),y


def min_dist(s):
    return round(s,6)


def grade_proof(profiles, meta, at_junction):
    p0,p1,p2=(meta[k]["xz"] for k in PORTALS)
    y0,y1,y2=(meta[k]["y_centre_m"] for k in PORTALS)
    ex,ez=add(p1,p0,-1)
    fx,fz=add(p2,p0,-1)
    den=ex*fz-ez*fx
    g=(( (y1-y0)*fz-(y2-y0)*ez )/den, (ex*(y2-y0)-fx*(y1-y0))/den)
    by_kind={"carriageway":[],"kerb_footway":[]}
    for k,(rid,s,_,half,_) in PORTALS.items():
        for u in (-half-1.96,-half-.16,-half,-half*.75,-half*.25,0.,half*.25,half*.75,half,half+.16,half+1.96):
            p,c=point_on(profiles[rid],s,u)
            y=profile_y(c,u,half)
            flat=y0+dot(g,add(p,p0,-1))
            by_kind["carriageway" if abs(u)<=half else "kerb_footway"].append(abs(y-flat))
    # Retain R401 surveyed grade/crown. R402 reaches the true surveyed
    # carriageway edge at a slightly different station across its width.
    # A 4–12m Hermite-style smoothstep samples a possible surface blend
    # from that preserved R401 edge; both crossings are explicitly not
    # flattened/relocated by this numerical feasibility exercise.
    R=profiles["R401"]; S=profiles["R402"]
    j_s=at_junction["R401"]["s_m"]
    j,_,_,normal=profile_frame(R,j_s)
    west_sign=math.copysign(1.,dot(normal,add(authored_at(S,5)[0],j,-1)))
    edge_ratio=[]
    for u in (-3.5,-1.75,0.,1.75,3.5):
        def target(s):
            pp,y=point_on(S,s,u)
            return pp,profile_y(y,u,3.5)
        lo,hi=0.,12.
        for _ in range(36):
            m=(lo+hi)*.5
            if west_sign*dot(normal,add(target(m)[0],j,-1))<3.65:lo=m
            else:hi=m
        edge=(lo+hi)*.5
        pp,_=target(edge)
        _,pr_s,_=project(R,pp)
        # Local exact R401 offset; pin the authored shared through-road
        # plane/survey at this edge instead of replacing the spine.
        _,spine_y,_,_=profile_frame(R,pr_s)
        contact=spine_y-crown(3.65)
        mismatch=target(edge)[1]-contact
        transitions=[]
        for blend in (4.,8.,12.):
            grade=[]
            def z(s):
                r=max(0.,min(1.,(s-edge)/blend))
                w=r*r*(3.-2.*r)
                return contact*(1.-w)+target(s)[1]*w
            a=[edge+blend*i/80 for i in range(81)]
            for x,y in zip(a,a[1:]):
                grade.append(abs(z(y)-z(x))/math.dist(target(x)[0],target(y)[0]))
            transitions.append(dict(blend_m=blend, settles_before_pc36=edge+blend<7.097,
                                    settles_before_pc40=edge+blend<10.138,
                                    sampled_max_longitudinal_pct=round(100*max(grade),5)))
        edge_ratio.append(dict(r402_offset_m=u,edge_chainage_m=round(edge,5),
                               unblended_seam_step_mm=round(1000*mismatch,5),transitions=transitions))
    return dict(flat_centre_pin_plane={"grade_pct":round(100*math.hypot(*g),5),
                    "max_portal_errors_mm":{k:round(1000*max(v),5) for k,v in by_kind.items()}},
                retained_spine_branch_edge_blend=edge_ratio,
                caveat="Grade probe only: smoothstep ordinates use an R401 edge witness and R402 survey crown, not authored junction floor or accessible crossing kerbs.")


def analyze():
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    profiles={r["id"]:r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({r["id"]:r["stations_m_x_z_y"] for r in get("R7_4_Integration_and_Stunt_Register.json")["terrain_profile_overrides"]})
    j=next(q for q in traffic["junctions"] if q["id"]=="J22")["point_xz"]
    cross={q["id"]:q for q in traffic["physical_crossing_candidates"] if q["id"] in {"PC36","PC40"}}
    guards={k:v for k,_,v in plan_shapes(plan) if k not in ("R401","R402")}
    reserves=registered_buffers(traffic)
    for k,q in cross.items():
        guards[k]=line(q["ends"][0]).Buffer(6.,24)
    at_junction={}
    for road in {"R401","R402"}:
        off,s,y=project(profiles[road],j)
        at_junction[road]=dict(s_m=round(s,8),plan_projection_offset_m=round(off,6),y_m=round(y,6))
    keep=None
    arms={}
    meta={}
    for name,(road,s,d,w,status) in PORTALS.items():
        p,y,t,_=profile_frame(profiles[road],s)
        u=add((0.,0.),t,d)
        arms[name]=(p,u,w)
        clip=box(p,u,0.,100.,100.)
        keep=clip if keep is None else keep.Intersection(clip)
        meta[name]=dict(road=road,s_m=s,status=status,xz=p,y_centre_m=y,inward_xz=u)
    core=union(box(p,u,0.,math.dist(p,j)+3.,w) for p,u,w in arms.values()).Intersection(keep)
    reach=[]
    for a,b in itertools.combinations(meta,2):
        p,q=meta[a],meta[b]
        dist=math.dist(p["xz"],q["xz"])
        diff=abs(p["y_centre_m"]-q["y_centre_m"])
        reach.append(dict(arms=[a,b],chord_m=round(dist,5),level_gap_mm=round(diff*1000,5),chord_grade_pct=round(diff*100/dist,5)))
    candidates=[]
    for radius in (0.,2.,4.,6.):
        pavement=core if not radius else core.Buffer(radius,32).Buffer(-radius,32).Union(core).Intersection(keep)
        formation=pavement.Buffer(2.61,32).Intersection(keep)
        margins={}
        for k in ("W404","K5-02","W401","PC36","PC40"):
            margins[k]=dict(formation_clearance_m=min_dist(formation.Distance(guards[k])),
                            formation_overlap_m2=min_dist(formation.Intersection(guards[k]).GetArea()),
                            paving_overlap_m2=min_dist(pavement.Intersection(guards[k]).GetArea()))
        turns=[]
        for a,b in [("south","west"),("west","south"),("north","west"),("west","north")]:
            paved=union([pavement]+[box(p,u,-15.,.0001,w) for p,u,w in (arms[a],arms[b])])
            for t,(front,rear,w,turn) in VEHICLES.items():
                track=poses(arms[a],arms[b],turn)
                max_out=0.
                stopped_near={}
                pad=VEHICLE_CLEAR+STEP*(1+math.hypot(max(front,rear),w)/turn)
                for p,u in track:
                    hull=box(p,u,-rear,front,w).Buffer(pad,12)
                    max_out=max(max_out,hull.Difference(paved).GetArea())
                    for k in ("W404","K5-02"):
                        stopped_near[k]=max(stopped_near.get(k,0.),hull.Intersection(guards[k]).GetArea())
                turns.append(dict(arms=[a,b],proxy=t,samples=len(track),max_outside_paving_m2=min_dist(max_out) if track else None,
                                  fits_paving=bool(track) and max_out<1e-7,
                                  max_path_intrusion_m2={k:min_dist(x) for k,x in stopped_near.items()}))
        candidates.append(dict(radius_m=radius,formation_m2=min_dist(formation.GetArea()),
                               paving_m2=min_dist(pavement.GetArea()),margins=margins,turns=turns))
    alternatives=[]
    for tag,l,r in [("dual",6.26,6.26),("left",6.26,4.48),("right",4.48,6.26)]:
        through=geometry(profiles["R401"],98.75,123.75,l,r,.05)
        nearest=sorted((through.Distance(v),k) for k,v in guards.items())
        alternatives.append(dict(section=tag,hard_gap_m=25.,formation_area_m2=min_dist(through.GetArea()),
                                 nearest_m={k:min_dist(d) for d,k in nearest[:8]},
                                 intersection_m2={k:min_dist(through.Intersection(guards[k]).GetArea()) for k in ("W404","K5-02","PC36","PC40")},
                                 reserved_junction_overlap_m2=min_dist(through.Intersection(reserves["R401"]["J22"]).GetArea())))
    return dict(status="HOLD_J22_PC36_PC40_AS_ONE_DESIGN_NO_NEW_ASPHALT",
                at_registered_junction=j, projected=at_junction, surveyed_portals=meta, portal_chords=reach,
                grade_probe=grade_proof(profiles,meta,at_junction),
                shared_6m_crossing_buffer_overlap_m2=min_dist(guards["PC36"].Intersection(guards["PC40"]).GetArea()),
                branch_crossing_chainages_m={k:q["chainage_m"] for k,q in cross.items()},
                crossing_separation_m=round(cross["PC40"]["chainage_m"]-cross["PC36"]["chainage_m"],3),
                t_options=candidates, r401_only_options=alternatives,
                limits="Virtual centreline turns and plan/crossfall calculations, no built swept paths, independent lane turns, protective timing, law/standards approval or native runtime changes. Every J22 portal stays closed.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    report=json.dumps(analyze(),indent=2,sort_keys=True)+"\n"
    if a.verify and TARGET.read_text()!=report:
        raise SystemExit("J22 report differs")
    print(report,end="")

if __name__=="__main__":
    main()
