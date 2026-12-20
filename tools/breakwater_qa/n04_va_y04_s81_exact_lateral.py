"""Pin hard-edge and macro-return triangle breakpoints on the N04 draft."""
import json
import math
import argparse
from pathlib import Path

from n04_va_y04_s81_hard_rim import geometry, height, ogr, points, segments
from n04_va_y04_s81_relocated_rim import FEATHER, LIMIT, MACRO
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def run(path, z0, z1, rim_xs):
    witness=json.loads(path.read_text())
    assert not witness["failures"] and (witness["locked_gate_native_hits"],
                    witness["original_held_panel_native_hits"])==(10,12)
    src=[(k,i,f,g) for k,fs in witness["native_triangles"].items() for i,f in enumerate(fs)
         if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,i,f,g in src if k not in (FEATHER,MACRO))
    support=union(g for _,_,_,g in src)
    results=[]
    for rim_x in rim_xs:
        front,back=[],[]
        rail=geometry(ogr.wkbLineString,[(rim_x,z0),(rim_x,z1)])
        zs={z0,z1}
        zs.update(v[1] for v in points(hard.Boundary()) if z0<v[1]<z1)
        for k,_,_,g in src:
            if k in (FEATHER,MACRO):
                zs.update(v[1] for v in points(g.Boundary().Intersection(rail)) if z0<v[1]<z1)
        keep=[]
        for z in sorted(zs):
            if not keep or z-keep[-1]>1e-8:
                keep.append(z)
        for z in keep:
            a=min(points(hard.Intersection(geometry(ogr.wkbLineString,[(-81.,z),(-79.25,z)]))))
            b=(rim_x,z)
            pcs=list(segments([a,b],src))
            assert pcs and pcs[-1]["owner"]==MACRO
            anchors=[f for k,i,f,g in src if k not in (FEATHER,MACRO)
                     and g.Distance(geometry(ogr.wkbPoint,[a]))<1e-8]
            assert anchors
            front.append([a[0],max(height(f,a) for f in anchors),z])
            back.append([b[0],pcs[-1]["height_m"][1],z])
        ring=polygon([xz(v) for v in front+back[::-1]])
        assert ring.IsValid()
        gradients=[]
        for a,b,c,d in zip(front,back,front[1:],back[1:]):
            for u,v,w in ((a,b,c),(b,d,c)):
                sx=(height((u,v,w),(u[0]+1,u[2]))-u[1])*100
                sz=(height((u,v,w),(u[0],u[2]+1))-u[1])*100
                gradients.append(math.hypot(sx,sz))
        results.append(dict(rim_x=rim_x, front=front,back=back, triangle_count=len(gradients),
                      max_draft_grade_percent=max(gradients), area_m2=area(ring),
                      hard_overlap_m2=area(ring.Intersection(hard)),
                      unsupported_area_m2=area(ring.Difference(support))))
    return dict(scope="KNOWN_LATERAL_CORRIDOR_ONLY_ENDS_NOT_JOINED",grade_limit_percent=LIMIT,
                holds=[10,12],credit_m=0,trials=results)


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("--z",nargs=2,type=float,default=(220.9,222.65))
    p.add_argument("--rim-x",nargs="+",type=float,default=(-80.45,-80.55))
    args=p.parse_args()
    print(json.dumps(run(args.source,*args.z,args.rim_x),indent=2))
