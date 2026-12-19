#!/usr/bin/env python3
"""Road tie-in design screen, not a constructed/approved junction or swept path."""
import argparse
import json
import math
from pathlib import Path
from itertools import combinations


def at_radius(points, origin, arm, distance):
    work = list(reversed(points[:arm+1])) if origin == 'reverse' else points[arm:]
    left = distance
    for p, q in zip(work,work[1:]):
        size = math.dist(p,q)
        if left <= size:
            return [p[i]+left/size*(q[i]-p[i]) for i in range(2)]
        left -= size
    return None


def close_profile(rows, anchor):
    result = (float('inf'),None,None)
    for a,b in zip(rows,rows[1:]):
        vec=[b[1]-a[1], b[2]-a[2]]
        norm=sum(x*x for x in vec)
        if norm < 1e-12:
            continue
        s=min(1.,max(0.,sum((anchor[k]-a[k+1])*vec[k] for k in range(2))/norm))
        point=[a[k+1]+s*vec[k] for k in range(2)]
        des=(math.dist(anchor,point),a[0]+s*(b[0]-a[0]),a[3]+s*(b[3]-a[3]))
        if des[0] < result[0]:
            result = des
    dist, chain, height=result
    return {'projected_chainage_m':round(chain,3),'source_profile_offset_m':round(dist,3),
            'source_height_y_m':round(height,4)}


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('source',type=Path)
    cli.add_argument('out',type=Path)
    args=cli.parse_args()
    def read(n):return json.loads((args.source/n).read_text())
    master=read('Breakwater_Docks_Masterplan_R7_1.json')
    survey=read('Breakwater_Docks_R7_1_Terrain_and_Levels.json')
    reg=read('R7_2_Traffic_and_Detail_Register.json')
    roads={r['id']:r for r in master['items'] if r.get('layer')=='roads'}
    levels={r['id']:r for r in survey['road_profiles']}
    nodes={r['id']:r for r in reg['junctions']}
    out={'status':'Unbuilt held schematic preflight from exact survey. No yard, access or operation approved.',
         'footprint_policy':'One shared junction formation; avoid stacking road colliders or separate overlap cuts.',
         'nodes':{}}
    for ident in ['J05','J08']:
        node=nodes[ident]; anchor=node['point_xz']
        arms=[]
        for road in node['roads']:
            row=roads[road]
            points=row['points']
            index=next(i for i,p in enumerate(points) if math.dist(p,anchor)<.001)
            for side,adjust in [('reverse',-1),('forward',1)]:
                if not 0<=index+adjust<len(points):
                    continue
                lead=points[index+adjust]
                tangent=[lead[k]-anchor[k] for k in range(2)]
                tangent=[x/math.hypot(*tangent) for x in tangent]
                arms.append({'name':f'{road} {side}','road':road,'side':side,'width':row['width'],
                    'vector':tangent,'sample':{str(radius):at_radius(points,side,index,radius) for radius in [12,18,24,30,36]}})
        pairs=[]
        for a,b in combinations(arms,2):
            if a['road']==b['road']:
                continue
            cosine=sum(x*y for x,y in zip(a['vector'],b['vector']))
            angle=math.degrees(math.acos(max(-1.,min(1.,cosine))))
            clearance={}
            for distance in ['12','18','24','30','36']:
                pa,pb=a['sample'][distance],b['sample'][distance]
                if pa and pb:
                    spacing=math.dist(pa,pb)
                    clearance[distance]={'centreline_spacing_m':round(spacing,3),
                        'rough_full_width_margin_m':round(spacing-(a['width']+b['width'])/2-2*2.61,3)}
            pairs.append({'arms':[a['name'],b['name']],'approach_separation_deg':round(angle,3),
                          'comparative_spacing_at_equal_chainages':clearance})
        profiles={r:close_profile(levels[r]['stations_m_x_z_y'],anchor) for r in node['roads']}
        out['nodes'][ident]={'point_xz_m':anchor,'roads':node['roads'],'source_priority':node['priority'],
            'source_grade_at_anchor':profiles,'arms':arms,'opposed_arm_spacing':pairs}
    c={v['id']:v for v in reg['physical_crossing_candidates']}
    a,b=c['PC20'],c['PC30']
    out['nodes']['J05']['paired_crossing_reservations']={
       'ids':['PC20','PC30'],'chainages_m':[a['chainage_m'],b['chainage_m']],
       'plan_distance_m':round(math.dist(a['point_xz'],b['point_xz']),3),
       'next_step':'Review one coordinated protected crossing design while retaining both route alignments and their separate footway access.'}
    out['nodes']['J08']['next_step']='Model N03 priority and the closely angled N12+N04 subsidiary entries in one closed formation, preserving all reserves. Test design vehicle clearances and crossfall, then tie into old slabs; no standalone T-junction assumption.'
    out['limitations']=['Equal-chainage spacing minus widths is a conservative sketch cue, not measured turning or native overlap.',
                        'Levels are surveyed profile interpolation only; no revised grade approval, release, or real planning standard claim.']
    args.out.write_text(json.dumps(out,indent=2)+'\n')


if __name__=='__main__':
    main()
