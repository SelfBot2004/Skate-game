"""Screen uncredited straight surveyed footways; do not activate or credit a route."""
import argparse
from collections import defaultdict
from itertools import pairwise
import json
import math
from pathlib import Path

from osgeo import ogr

from e05_pc18_approach_grade import G, macro
from k324_walk_screen import footprint_checks, hold_shapes, physical, reserve_geometry, strip, add, scale
from next_road_spans import get
from w402_lower_extension_screen import context

QA=Path("docs/breakwater-docks/qa")
WIDTH_MIN=1.8
HOLD_MARGIN=1.25
GUARD=.40
STEP=.25


def build_guard_index(plan,traffic):
    g,_,land=reserve_geometry()
    g.update(context()[3])
    g.update({k:v[2] for k,v in hold_shapes(traffic).items()})
    for row in plan:
        if row['layer'] in ('paths','roads','skate_routes','parking_access'):
            obstacle=physical(row)
            if obstacle is not None:
                g[row['id']]=obstacle
    witnesses=json.loads(Path('examples/breakwater_r74/n05_shed_link/protected_witnesses.json').read_text())
    for name,points in witnesses.items():
        for i,(x,z) in enumerate(points):
            p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(x,z)
            g[f'shed_witness/{name}/{i}']=p
    return g,land


def ledger_index():
    used=defaultdict(list)
    unknown=set()
    for r in json.loads((QA/'footway-pass-summary.json').read_text())['credited_fixtures']:
        known={x['path']:x for x in r.get('coverage_intervals',[]) if x['axis']=='plan_chainage'}
        for item in r['path_ids']:
            if item not in known: unknown.add(item)
        for row in r.get('coverage_intervals',[]):
            if row['axis']=='plan_chainage':
                used[row['path']].append(tuple(row['limits_m']))
    return used,unknown


def sweep(minimum, include_shared=False):
    plan=get('Breakwater_Docks_Masterplan_R7_1.json')['items']
    traffic=get('R7_2_Traffic_and_Detail_Register.json')
    guarded,land=build_guard_index(plan,traffic)
    known,unknown=ledger_index()
    candidates=[]
    considered=0
    outside_raster=[]
    for row in sorted(plan,key=lambda r:r['id']):
        rid=row['id'];width=row.get('width',0)
        eligible={'paths','skate_routes','parking_access'} if include_shared else {'paths'}
        if row['layer'] not in eligible or row.get('kind')!='line' or width<WIDTH_MIN or rid in unknown:
            continue
        considered+=1
        start=0.
        for leg,(a,b) in enumerate(pairwise(row['points'])):
            length=math.dist(a,b)
            chainage=start
            start+=length
            if length < minimum+2*HOLD_MARGIN:
                continue
            direction=tuple((y-x)/length for x,y in zip(a,b))
            def axis(s):return add(a,scale(s,direction))
            def shape(lo,hi,margin):return strip(axis(lo),axis(hi),direction,width*.5+margin)
            env=shape(0.,length,.25).GetEnvelope()
            local=[(k,g,(x,y,z,w)) for k,g in guarded.items() if k!=rid for x,y,z,w in [g.GetEnvelope()]
                   if not (x>env[1]+4. or y<env[0]-4. or z>env[3]+4. or w<env[2]-4.)]
            def free(lo,hi):
                if any(min(hi+chainage+HOLD_MARGIN,b)-max(lo+chainage-HOLD_MARGIN,a)>-GUARD for a,b in known[rid]):
                    return False
                probe=shape(lo-HOLD_MARGIN,hi+HOLD_MARGIN,.25)
                return land.Contains(probe) and not footprint_checks(probe,local,GUARD)
            n=math.floor((length-2*HOLD_MARGIN)/STEP+1e-9)
            run=None
            for i in range(n+1):
                left=HOLD_MARGIN+i*STEP
                ok=i<n and free(left,left+STEP)
                if ok and run is None:
                    run=left
                if ok or run is None:
                    continue
                lo,hi=run,left
                run=None
                if hi-lo<minimum-1e-9:
                    continue
                deck=shape(lo,hi,.16)
                guard=shape(lo-HOLD_MARGIN,hi+HOLD_MARGIN,.25)
                match=footprint_checks(guard,local,4.)
                assert land.Contains(deck) and (not match or match[0][0]>=GUARD)
                sample=[axis(lo+j*STEP) for j in range(round((hi-lo)/STEP)+1)]
                def in_grid(point):
                    x,z=((v-G[f"{k}_origin"])/G['step'] for k,v in zip('xz',point))
                    rows=G["rows_z_cols_x"]
                    return 0<=z<len(rows)-1 and 0<=x<len(rows[math.floor(z)])-1
                if not all(map(in_grid,sample)):
                    outside_raster.append([rid,chainage+lo,chainage+hi])
                    continue
                ys=[macro(p) for p in sample]
                grade=100*max(abs(y-x)/STEP for x,y in pairwise(ys))
                candidates.append(dict(id=rid,register_layer=row["layer"],leg_index=leg,limits_plan_m=[chainage+lo,chainage+hi],
                    length_m=hi-lo,width_m=width,origin_xz=axis(lo),far_xz=axis(hi),heading=direction,
                    nominal_footprint_m2=deck.GetArea(),conservative_footprint_m2=guard.GetArea(),
                    macro_source_peak_center_grade_pct=grade,nearest_keepouts_m=match[:3],
                    previously_credited_plan_stations=known[rid]))
    return dict(scope='candidate prioritization only; no native geometry or metre credit',minimum_m=minimum,
                include_shared_survey_corridors=include_shared,screened_survey_lines=considered,processed_guard_shapes=len(guarded),
                grid_step_m=STEP,ends_before_survey_vertices_m=HOLD_MARGIN,guard_buffer_m=GUARD,
                guard_margin_beyond_clear_width_m=.25,route_dependent_access_is_not_released=True,
                outside_authored_macro_raster=outside_raster,
                candidates=sorted(candidates,key=lambda x:(-x['length_m'],x['macro_source_peak_center_grade_pct'],x['id'])))


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--minimum-m',type=float,default=8.)
    p.add_argument('--include-shared',action='store_true')
    p.add_argument('--limit',type=int)
    p.add_argument('--only',nargs='+')
    a=p.parse_args()
    if a.minimum_m<4 or (a.limit is not None and a.limit<1): p.error('minimum must be at least 4m and limit positive')
    report=sweep(a.minimum_m,a.include_shared)
    report['candidate_count_unfiltered']=len(report['candidates'])
    if a.only:
        report['requested_survey_ids']=a.only
        report['candidates']=[r for r in report['candidates'] if r['id'] in a.only]
    if a.limit is not None:
        report['candidates']=report['candidates'][:a.limit]
    print(json.dumps(report,indent=2))
