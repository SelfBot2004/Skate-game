#!/usr/bin/env python3
"""Audit literal J16 native source and plan disjoint future ownership cuts."""
import argparse
from collections import Counter
import json
from pathlib import Path
import struct

from east_link_reservations import guards
from e03_west_footprint import union
from j16_p71d_positive_footway_emit import established
from j16_p71d_positive_partition import point
from next_road_spans import get, polygon


def f32(x):
    return struct.unpack('<f',struct.pack('<f',x))[0]


def faces(rows,lo,hi):
    return [[(tuple(v['su']),tuple(v['xyz'])) for v in row['vertices']] for row in rows
            if all(f32(lo)<=v['su'][1]<=f32(hi) for v in row['vertices'])]


def projected(ts):
    return union([[(p[0],p[2]) for _,p in t] for t in ts])


def rail(ts,u):
    return {(s,p) for t in ts for ((s,w),p) in t if w==f32(u)}


def audit(r):
    assert r['checks_failed']==0 and not r['failures']
    old=r['fade']['faces']
    w,v,k=(faces(old,a,b) for a,b in [(3.16,4.96),(4.96,5.61),(2.99,3.16)])
    stations=[14.25+i*.25 for i in range(6)]
    ramp={tuple(stations[i:i+2]):2 for i in range(5)}
    assert all(Counter(tuple(sorted({s for (s,_),_ in t})) for t in area)==ramp
               for area in (w,v))
    assert rail(w,4.96)==rail(v,4.96) and len(rail(w,4.96))==6
    assert rail(w,3.16)==rail(k,3.16) and len(rail(w,3.16))==6
    existing_walk=faces(r['old_positive_walk']['faces'],3.16,4.96)
    existing_verge=faces(r['old_positive_verge']['faces'],4.96,5.61)
    for section,old_section,u in [(w,existing_walk,3.16),(w,existing_walk,4.96),(v,existing_verge,5.61)]:
        a={p for s,p in rail(section,u) if s==15.5}
        b={p for s,p in rail(old_section,u) if s==15.5}
        assert len(a)==1 and a==b

    def prefix(ts,lo,hi):
        seam={u:(p[0],p[2]) for u in (lo,hi) for s,p in rail(ts,u) if s==14.25}
        assert set(seam)=={lo,hi}
        ss=[8.5+i*.05 for i in range(115)]+[14.25]
        def xy(s,u):
            return seam[u] if s==14.25 else point(s,u)
        return union([[xy(a,lo),xy(b,lo),xy(b,hi),xy(a,hi)] for a,b in zip(ss,ss[1:])])

    wp,vp=prefix(w,3.16,4.96),prefix(v,4.96,5.61)
    wg,vg,tg=map(projected,(w,v,k))
    walk,verge=wp.Union(wg),vp.Union(vg)
    areas=[walk,verge,wp,vp,wg,vg,tg]
    assert all(not x.IsEmpty() and x.IsValid() for x in areas)
    assert walk.GetGeometryName()==verge.GetGeometryName()=='POLYGON'
    assert all(a.Intersection(b).GetArea()==0 for a,b in [(walk,verge),(wp,wg),(vp,vg),(wg,tg),(vg,tg)])
    cap=r['cap']
    cap_plan=polygon(cap['footprint'])
    assert cap['id']=='E04P71ApproachStartHold' and cap['terminal']==15.5
    assert cap['terminal_clearance']>=.018 and cap['retained_bidirectional_hits']==10
    combined=walk.Union(verge)
    assert combined.Intersection(cap_plan).GetArea()==0
    old_intersection=cap_plan.Intersection(projected(existing_walk)).GetArea()
    assert old_intersection>0
    guard=guards('E04',get('R7_2_Traffic_and_Detail_Register.json'))
    nearest=sorted((combined.Distance(v),k) for k,v in guard.items())
    assert nearest[0][0]>=.40
    report={'scope':'HELD_ACTUAL_SOURCE_PROJECTED_REPLACEMENT_PLAN_ONLY',
        'existing_fade_faces':[len(w),len(v)],'retained_toe_faces':len(k),
        'exact_shared_pins':[len(rail(w,3.16)),len(rail(w,4.96))],
        'footway_m2':walk.GetArea(),'nontravel_verge_m2':verge.GetArea(),
        'old_fade_to_remove_m2':[wg.GetArea(),vg.GetArea()],
        'prefix_to_cut_from_macro_m2':[wp.GetArea(),vp.GetArea()],
        'old_new_prefix_plan_overlap_m2':[wp.Intersection(wg).GetArea(),vp.Intersection(vg).GetArea()],
        'nearest_protected_m':nearest[:4],'retained_cap_min_clearance_m':cap['terminal_clearance'],
        'candidate_to_cap_m':combined.Distance(cap_plan),'candidate_cap_overlap_m2':0.0,
        'existing_walk_cap_overlap_m2':old_intersection,
        'max_rim_y_change_m':max(abs(established(s,4.96)-p[1]) for s,p in rail(w,4.96)),
        'retained_cap_hits':cap['retained_bidirectional_hits'],'original_floor_rays':len(r['support'])}
    cuts={'scope':'DO_NOT_INSTALL; native rim owner and shoulder/kerb transitions unverified',
          'macro_prefix_once_wkt':[wp.ExportToWkt(),vp.ExportToWkt()],
          'replace_old_faces_by_literal_index':[[row['face_index'] for row in old if faces([row],3.16,4.96)],
                                                [row['face_index'] for row in old if faces([row],4.96,5.61)]],
          'retain_toe_unchanged_until_grade_weld':True}
    return report,cuts


if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('capture',type=Path)
    cli.add_argument('--cuts',action='store_true')
    a=cli.parse_args()
    raw=a.capture.read_text()
    prefix='J16_P71D_NATIVE_SOURCE '
    line=next((l[len(prefix):] for l in reversed(raw.splitlines()) if l.startswith(prefix)),raw)
    report,cuts=audit(json.loads(line))
    if a.cuts:
        report['diagnostic_cuts']=cuts
    print(json.dumps(report,indent=2))
