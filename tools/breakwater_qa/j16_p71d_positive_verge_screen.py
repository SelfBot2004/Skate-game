"""Offline positive verge proposal, intentionally not a riding or walking strip."""
import json
import math

from east_link_reservations import guards
from j16_p71d_grade_screen import ease, road_y
from j16_p71d_positive_footway_emit import S0, S1, BLEND_END, established
from j16_p71d_positive_partition import center, point, patch, source_xz, world_macro
from next_road_spans import get, polygon

EDGE, OUTER = 4.96, 5.61


def m(s,u):
    return world_macro(*point(s,u))


def verge(s,u):
    t=ease((s-S0)/(BLEND_END-S0))
    v=(u-EDGE)/(OUTER-EDGE)
    return (1-t)*m(s,u)+t*((1-v)*established(s,EDGE)+v*m(s,OUTER))


def walk_edge(s):
    t=ease((s-S0)/(BLEND_END-S0))
    return (1-t)*m(s,EDGE)+t*established(s,EDGE)


def cap_screen(combined, protected):
    """Evaluate the unchanged authored cap recipe, not a runtime capture."""
    station, terminal = 15.66, 15.5
    cx, cz = center(station)
    x, z = source_xz(station,1.)
    nx, nz = x-cx,z-cz
    tx, tz = nz,-nx
    cap=polygon([[cx+u*nx+a*tx,cz+u*nz+a*tz]
        for u,a in [(-3.27,-.09),(5.66,-.09),(5.66,.09),(-3.27,.09)]])
    def original_floor(s,u):
        d=abs(u)
        a=road_y(s,3.)
        if d<=3.:
            return road_y(s,u)
        if d<=3.029:
            return a+.12*(d-3.)/.029
        if d<=3.16:
            return a+.12
        apron,cut=(4.96,5.61) if u>=0 else (3.18,3.22)
        paved=a+.12+.015*(min(d,apron)-3.16)
        ratio=max(0,min(1,(d-apron)/(cut-apron)))
        return paved if d<=apron else paved+(m(s,math.copysign(cut,u))-paved)*ratio
    uu=[-3.27+8.93*i/32 for i in range(33)]
    samples=[original_floor(station+ds,u) for u in uu for ds in (-.09,0,.09)]
    clearance=min(-sum((a-b)*v for a,b,v in zip(source_xz(terminal,u),source_xz(station,u),(tx,tz)))-.09 for u in uu)
    old_walk=patch([15.5,15.75],3.16,4.96)
    span=max(samples)-min(samples)
    overlap=combined.Intersection(cap).GetArea()
    old_overlap=cap.Intersection(old_walk).GetArea()
    assert clearance>=.018 and span<=.49 and overlap==0 and old_overlap>0
    return dict(scope='AUTHORED_CAP_EMULATION_NOT_RUNTIME_CAPTURE',inset_m=.16,
        terminal_min_clearance_m=clearance,original_sample_count=len(samples),floor_range_m=span,
        proposed_overlap_m2=overlap,proposed_end_to_cap_m=combined.Distance(cap),
        old_walk_overlap_m2=old_overlap,p71_clearance_m=cap.Distance(protected['P71']),
        p71d_clearance_m=cap.Distance(protected['P71-D']))


def run():
    # Historic 25 cm fade stations are literal in the proposed
    # projection partition; upstream emulation is sampled at 5 cm.
    old=[14.25+i*.25 for i in range(6)]
    ss=[S0+i*.05 for i in range(115)]+old
    us=[EDGE+i*.05 for i in range(13)]+[OUTER]
    def xyz(s,u):
        return (*point(s,u),verge(s,u))
    peak=0.
    triangles=0
    for a,b in zip(ss,ss[1:]):
        for d,e in zip(us,us[1:]):
            for origin,nexts,nextu in ((xyz(a,d),xyz(b,d),xyz(a,e)),(xyz(b,e),xyz(a,e),xyz(b,d))):
                p,q=([x-y for x,y in zip(k,origin)] for k in (nexts,nextu))
                n=[p[(i+1)%3]*q[(i+2)%3]-p[(i+2)%3]*q[(i+1)%3] for i in range(3)]
                triangles+=1
                peak=max(peak,math.hypot(*n[:2])/abs(n[2]))
    shape,walk=patch(ss,EDGE,OUTER),patch(ss,3.16,EDGE)
    old_verge,new_verge=patch(old,EDGE,OUTER),patch(ss[-6:],EDGE,OUTER)
    old_difference=old_verge.SymDifference(new_verge).GetArea()
    overlap=shape.Intersection(walk).GetArea()
    assert old_difference==0 and overlap==0 and shape.IsValid() and walk.IsValid()
    p=guards('E04',get('R7_2_Traffic_and_Detail_Register.json'))
    near=sorted((shape.Distance(v),k) for k,v in p.items())[:4]
    assert near[0][0]>=.40
    ys=[verge(S1,EDGE),verge(S1,OUTER)]
    rise=abs(ys[1]-ys[0])
    audit=dict(scope='NONTRAVEL_VERGE_PLAN_ONLY_SOURCE_PROFILE_EMULATION',count=triangles,
        peak_resultant_ratio=peak,footprint_m2=shape.GetArea(),guard=near,
        walk_overlap_m2=overlap,old_fade_footprint_difference_m2=old_difference,
        end_y=ys,terminal_mean_ratio=rise/(OUTER-EDGE),min_width_at_053_m=rise/.053,
        inward_seam_y_error_m=max(abs(verge(s,EDGE)-walk_edge(s)) for s in ss),
        outer_macro_y_error_m=max(abs(verge(s,OUTER)-m(s,OUTER)) for s in ss),
        start_macro_y_error_m=max(abs(verge(S0,u)-m(S0,u)) for u in us))
    assert peak>.053 and max(audit[k] for k in ('inward_seam_y_error_m','outer_macro_y_error_m','start_macro_y_error_m'))<1e-12
    audit["old_cap_screen"] = cap_screen(shape.Union(walk),p)
    return audit


if __name__=='__main__':
    print(json.dumps(run(),indent=2))
