#!/usr/bin/env python3
"""Compare a held central strip and a full-width proposed E04 fade replacement."""
import json
import math
from itertools import pairwise
from j16_p71d_grade_screen import old_fade, road_y, macro, ease, footprint
from east_link_reservations import guards
from next_road_spans import get


def test(s0,s1,ds,u0,u1,du,y):
    nx=round((s1-s0)/ds)
    nz=round((u1-u0)/du)
    xs=[s0+(s1-s0)*i/nx for i in range(nx+1)]
    us=[u0+(u1-u0)*i/nz for i in range(nz+1)]
    ht=[[y(s,u) for u in us] for s in xs]
    result=(0.,0.,0.)
    for i,(a,b) in enumerate(pairwise(xs)):
        for j,(c,d) in enumerate(pairwise(us)):
            ps,pt,qs,qt=ht[i][j],ht[i][j+1],ht[i+1][j],ht[i+1][j+1]
            for m,n,s,u in ((qs-ps,pt-ps,a,c),(qt-pt,qt-qs,b,d)):
                result=max(result,(math.hypot(m/(b-a),n/(d-c)),s,u))
    return 2*nx*nz,result


def new_y(s,u):
    relief=.04*(1-ease((s-13.5)/2))
    if u>=-3:
        return road_y(s,u)+relief*max(0.,-u/3)**2
    edge,court=road_y(s,-3)+relief,macro(s,-4)
    from_edge=-.02+2*relief/3
    to_macro=(macro(s,-4.00001)-macro(s,-3.99999))/.00002
    t=-u-3
    return (2*t**3-3*t*t+1)*edge+(t**3-2*t*t+t)*from_edge+(-2*t**3+3*t*t)*court+(t**3-t*t)*to_macro


def run():
    p=guards("E04",get("R7_2_Traffic_and_Detail_Register.json"))
    drive=footprint(8.5,13.5,-4,-3).Difference(p["P71"])
    hard=footprint(8.5,15.5,-3,3)
    fade=footprint(14.25,15.5,-3,3)
    report=dict(old_middle=test(14.25,15.5,.025,-1.85,1.85,.05,old_fade),
        old_wider=test(14.25,15.5,.025,-1.90,1.90,.05,old_fade),
        new_road=test(8.5,15.5,.05,-3,3,.05,new_y),
        new_old_fade=test(14.25,15.5,.025,-3,3,.05,new_y),
        new_apron=test(8.5,13.5,.05,-4,-3,.05,new_y),
        surveyed_cap_pin_y_error_m=max(abs(road_y(15.5,-3+i*.05)-new_y(15.5,-3+i*.05)) for i in range(121)),
        court_edge_pin_max_error_m=max(abs(macro(8.5+i*.05,-4)-new_y(8.5+i*.05,-4)) for i in range(101)),
        apron_outside_drive_m2=drive.Difference(p["P71-D"]).GetArea(),
        apron_court_overlap_m2=drive.Intersection(p["P71"]).GetArea(),
        hard_court_clearance_m=hard.Distance(p["P71"]),fade_hard_area_to_replace_m2=fade.GetArea(),
        old_if_not_replaced_edge_step_m=max(abs(new_y(14.25+i*.025,u)-old_fade(14.25+i*.025,u)) for i in range(51) for u in (-3,3)),
        status="HELD_PLAN_ONLY_KEEP_OLD_CAP_TEST_EXACT_PINS_BEFORE_ANY_REPLACEMENT")
    report["old_tested_strips_meet_limit"]=[report[k][1][0]<=.053 for k in ("old_middle","old_wider")]
    assert report["new_old_fade"][1][0]<.053 and report["new_apron"][1][0]<.053
    assert report["apron_court_overlap_m2"]==0. and report["old_if_not_replaced_edge_step_m"]>.05
    return report


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
