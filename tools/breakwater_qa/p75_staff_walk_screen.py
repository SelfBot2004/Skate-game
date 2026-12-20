"""Conservative no-spend survey screen for the capped P75-W footway."""
import json
import math
from pathlib import Path
from osgeo import ogr

from e05_pc18_approach_grade import macro
from k324_walk_screen import physical, hold_shapes, footprint_checks, get, reserve_geometry, strip, add, scale, cap
from next_road_spans import polygon
from w402_lower_extension_screen import context


def screen():
    plan=get('Breakwater_Docks_Masterplan_R7_1.json')['items']
    traffic=get('R7_2_Traffic_and_Detail_Register.json')
    g,_,land=reserve_geometry()
    g.update(context()[3])
    g.update({k:v[2] for k,v in hold_shapes(traffic).items()})
    for row in plan:
        if row['layer'] in ('paths','roads','skate_routes','parking_access'):
            geom=physical(row)
            if geom is not None:
                g[row['id']]=geom
    witnesses=json.loads(Path('examples/breakwater_r74/n05_shed_link/protected_witnesses.json').read_text())
    for name,pts in witnesses.items():
        for i,(x,z) in enumerate(pts):
            p=ogr.Geometry(ogr.wkbPoint)
            p.AddPoint_2D(x,z)
            g[f'shed_witness/{name}/{i}']=p
    surveyed=next(r for r in plan if r['id']=='P75-W')
    lo,hi=2.,23.5
    a,b=surveyed['points'][:2]
    length=math.dist(a,b)
    assert surveyed['width']==2. and 0.<lo<hi<length
    d=tuple((v-u)/length for u,v in zip(a,b))
    def axis(s):
        return add(a,scale(s,d))
    form=strip(axis(lo),axis(hi),d,1.16)
    caps=[cap(axis(s),d,1.16) for s in (lo+.22,hi-.22)]
    checked=[(k,v,v.GetEnvelope()) for k,v in g.items() if k!='P75-W']
    assert land.Contains(form) and form.IsValid() and not footprint_checks(form,checked,.4)
    # Trigonometric construction leaves only sub-nanometre representation noise.
    assert all(form.Buffer(1e-8).Contains(q) for q in caps)
    nearest=footprint_checks(form,checked,24.)
    court=next(r for r in plan if r['id']=='P75')['geometry']['coordinates'][0]
    origin=court[1]
    u=tuple((x-y)/math.dist(court[2],origin) for x,y in zip(court[2],origin))
    v=tuple((x-y)/math.dist(court[0],origin) for x,y in zip(court[0],origin))
    def local(i,j):
        return add(add(origin,scale(i,u)),scale(j,v))
    old_hold=polygon([local(i,j) for i,j in [(4.81,12.30),(10.39,12.30),(10.39,12.54),(4.81,12.54)]])
    heights=[]
    max_cross=0.
    for i in range(87):
        x=axis(lo+i*.25)
        y=macro(x)
        heights.append(y)
        for offs in [-1.16,-1.,-.5,0.,.5,1.,1.16]:
            p=add(x,scale(offs,(-d[1],d[0])))
            max_cross=max(max_cross,abs(macro(p)-y))
    assert form.Distance(old_hold)>.4
    def ring(geom):
        return [list(x) for x in geom.GetGeometryRef(0).GetPoints()]
    return dict(scope='AUTHORED_PLAN_AND_SUBSTRATE_SCREEN_ONLY',survey='P75-W',
                chainage_m=[lo,hi],clear_width_m=2.,heading=d,origin_xz=axis(lo),far_xz=axis(hi),
                guards=len(checked),nearest_keepouts_m={k:d for d,k in nearest[:8]},
                formation_area_m2=form.GetArea(),formation_xz=ring(form),caps_xz=[ring(q) for q in caps],
                old_p75_drive_hold_clearance_m=form.Distance(old_hold),authored_grade_check_points=87*7,
                macro_peak_longitudinal_grade_pct=400*max(abs(x-y) for x,y in zip(heights,heights[1:])),
                macro_peak_cross_delta_mm=1000*max_cross)


if __name__=='__main__':
    print(json.dumps(screen(),sort_keys=True,indent=2))
