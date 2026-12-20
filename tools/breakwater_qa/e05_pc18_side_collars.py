#!/usr/bin/env python3
"""Packed E05 side collars. Outer macro plane attachment remains held."""
from itertools import pairwise
import json
import math
from pathlib import Path
from struct import pack, unpack

from e05_pc18_approach_grade import make,R,macro,dx,dz,grad
from e05_pc18_ownership_screen import taper_form
from east_link_reservations import guards,get
from next_road_spans import polygon,geometry,point

QA=Path("docs/breakwater-docks/qa")


def packed(p):
    return unpack("<fff",pack("<fff",*p))


def outline(rows):
    rim=rows[0]+[r[-1] for r in rows[1:]]+rows[-1][-2::-1]+[r[0] for r in rows[-2:0:-1]]
    return polygon([p[:2] for p in rim])


def collar(rows,side,adj,sign,length,form):
    first=next(i for i,p in enumerate(rows[side]) if not form.Intersects(point(p[:2])))
    cols=[]
    for (x,z,y),(ix,iz,iy) in zip(rows[side][first:],rows[adj][first:]):
        def target(r):
            return x-r*dz*sign,z+r*dx*sign
        end=macro(target(length))
        m0=(y-iy)/math.dist((x,z),(ix,iz))
        m1=(macro(target(length+.0001))-end)/.0001
        w=.10
        c=(end-y-.5*w*(m0+m1))/(length-w)
        def at(k):
            h=(y+m0*k+(c-m0)*k*k/(2*w) if k<w else
               end-m1*(length-k)-(c-m1)*(length-k)**2/(2*w) if k>length-w else
               y+.5*w*(m0+c)+c*(k-w))
            return packed((*target(k),h))
        cols.append([at(i*.01) for i in range(round(length*100)+1)])
    grades=[]
    for a,b in pairwise(cols):
        for j in range(len(a)-1):
            for t in ((a[j],a[j+1],b[j]),(a[j+1],b[j+1],b[j])):
                grades.append(grad(*t)[0])
    return cols,grades


def screen():
    tr=json.loads((QA/"e05-pc18-approach-bounds.json").read_text())["sides"]["negative"]["tracks"]
    funcs=[make(t,.1) for t in tr]
    rows=[[packed(f(i*.01)) for i in range(159)] for f in funcs]
    form=taper_form(R,31.,48.505,44.233,.39,-1)
    hard=geometry(R,31,48.505,5.46,5.46,.025)
    apron=outline(rows)
    keep=guards("E05",get("R7_2_Traffic_and_Detail_Register.json"))
    permitted={"E05","PC18:1","K3-18","K3-07","K3-08"}
    out={}
    for name,i,j,sign,width in (("left",0,1,-1,1.10),("right",-1,-2,1,.40)):
        cols,grade=collar(rows,i,j,sign,width,form)
        area=outline(cols)
        assert area.IsValid()
        shared=area.GetBoundary().Intersection(apron.GetBoundary()).Length()
        spill=area.Difference(keep["PC18:1"]).GetArea()
        hard_overlap=area.Intersection(hard).GetArea()
        apron_overlap=area.Intersection(apron).GetArea()
        w3=min(area.Distance(keep[k]) for k in ["W3-09","W3-10"])
        distance,id=min((area.Distance(g),k) for k,g in keep.items() if k not in permitted)
        assert max(grade)<.053 and shared>0 and spill==hard_overlap==apron_overlap==0.0 and distance>=.40
        out[name]=dict(grade_peak_pct=100*max(grade),faces=len(grade),width_m=width,
            area_m2=area.GetArea(),shared_edge_m=shared,w3_clearance_m=w3,
            nearest_non_shared=[id,distance],outside_pc18_m2=spill,
            hard_overlap_m2=hard_overlap,apron_overlap_m2=apron_overlap,
            proposed_formation_overlap_m2=area.Intersection(form).GetArea())
    return dict(scope="PACKED_GRADE_AND_FOOTPRINT_ONLY_MACRO_ATTACH_HELD",collars=out)


if __name__=="__main__":
    print(json.dumps(screen(),indent=2))
