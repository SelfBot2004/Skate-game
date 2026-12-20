#!/usr/bin/env python3
"""Emit literal hard-ring 90-degree W404 closed miter, compact diagnostic only."""
import argparse
from hashlib import sha256
import json, math, struct
from pathlib import Path
from itertools import pairwise
from osgeo import ogr
from next_road_spans import line, point, polygon
from w404_miter_priority import insert

f32=lambda n:struct.unpack("<f",struct.pack("<f",n))[0]
xz=lambda p:(p[0],p[2])
def cross(a,b,c):
    return (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
def plane(p):
    a,b,c=p
    ax,az=xz(a); bx,bz=xz(b); cx,cz=xz(c)
    det=cross(xz(a),xz(b),xz(c))
    dx=((b[1]-a[1])*(cz-az)-(c[1]-a[1])*(bz-az))/det
    dz=((bx-ax)*(c[1]-a[1])-(cx-ax)*(b[1]-a[1]))/det
    return lambda x,z:a[1]+dx*(x-ax)+dz*(z-az),math.hypot(dx,dz)*100
def orient(t):
    # Godot clockwise top points upward (its y-up face normal).
    return t if cross(*map(xz,t))>0 else (t[0],t[2],t[1])
def geoms(g):
    if g.GetDimension()!=2:return
    if g.GetGeometryName()=="POLYGON":
        yield g
    else:
        for p in g:yield from geoms(p)
def nodes(g):
    if g.GetGeometryName()=="POINT":
        if not g.IsEmpty():yield g.GetPoint_2D()
    elif g.GetGeometryName() in ("LINESTRING","LINEARRING"):
        yield from [g.GetPoint_2D(i) for i in range(g.GetPointCount())]
    else:
        for p in g:yield from nodes(p)
def split(vertices,axis,k,side):
    if not vertices:return [],[]
    inside=[];outside=[]
    for a,b in pairwise(vertices+vertices[:1]):
        da,db=(a[axis]-k)*side,(b[axis]-k)*side
        if da>=0:inside.append(a)
        if da<=0:outside.append(a)
        if da*db<0:
            q=list((x+(y-x)*da/(da-db)) for x,y in zip(a,b)); q[axis]=k
            inside.append(tuple(q));outside.append(tuple(q))
    return list(dict.fromkeys(inside)),list(dict.fromkeys(outside))

def subtract_rect(vertices,box):
    out=[]
    for axis,k,side in [(0,box[0],1),(0,box[1],-1),(1,box[2],1),(1,box[3],-1)]:
        vertices,rem=split(vertices,axis,k,side)
        if len(rem)>=3:out.append(rem)
        if len(vertices)<3:return out
    return out

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("source",type=Path); a=ap.parse_args()
    raw=a.source.read_bytes(); js=json.loads(raw)
    old=js["original_arms"]
    east=old["W404EastArmFootway"];west=old["W404WestArmFootway"]
    er=sorted((tuple(map(f32,x)) for x in east["retained_terminal_ring_world_xyz"]),key=lambda p:-p[2])
    wr=sorted((tuple(map(f32,x)) for x in west["retained_terminal_ring_world_xyz"]),key=lambda p:-p[0])
    assert len(er)==len(wr)==11
    zone=insert(1.5)
    macro=[]; exposed=[]; boundary_owners=[]
    for ix,*ps in js["local_macro_faces"]["faces_world_xyz"]:
        vs=tuple(tuple(map(f32,p)) for p in ps)
        if abs(cross(*map(xz,vs)))<1e-12:continue
        gp=polygon(list(map(xz,vs))); py,_=plane(vs)
        macro.append((gp,py))
        pg=gp.Intersection(zone)
        overlap=pg.GetArea() if pg.GetDimension()==2 else 0.
        if overlap>1e-11:
            boundary_owners.append(ix)
            original=list(map(xz,vs))
            pieces=[fragment for p in subtract_rect(original,(-440.5,-436.75,88.5,91.5))
                    for fragment in subtract_rect(p,(-440.5,-437.5,91.5,96.))]
            made=0.
            for p in pieces:
                for j in range(1,len(p)-1):
                    t=(p[0],p[j],p[j+1]); area=abs(cross(*t))*.5
                    if area<1e-10:continue
                    made+=area
                    exposed.append((ix,orient(tuple((x,py(x,z),z) for x,z in t))))
            assert abs(made+overlap-gp.GetArea())<1e-7
        else:
            exposed.append((ix,vs))
    witnessed_toes=[]
    for arm in (east,west):
        for key in ("NorthTie","SouthTie"):
            for row in arm["parts"][key]["exact_fade_faces_world_xyz"]:
                v=[tuple(map(f32,p)) for p in row[1:]]
                if abs(cross(*map(xz,v)))<1e-12:continue
                witnessed_toes.append((polygon(list(map(xz,v))),plane(v)[0]))
    def mac(x,z):
        p=point((x,z))
        candidates=[py(x,z) for shape,py in macro if shape.Distance(p)<.000005]
        if not candidates:candidates=[py(x,z) for shape,py in witnessed_toes if shape.Distance(p)<.000005]
        if not candidates:
            raise ValueError(f"No source macro at {(x,z)}")
        assert max(candidates)-min(candidates)<.0001
        return candidates[0]
    # The old fade cut hides original macro along parts of each side for 1 m.
    # Its exact outer coordinates are macro-height samples verified in old host.
    old_samples={}
    for arm in (east,west):
        for cut in arm["source_fade_cuts_world_xyz"]:
            for p in cut:
                xx,yy,zz=map(f32,p);old_samples[(xx,zz)]=yy
    us=[-1.5,-1.375,-1.356,-1.29,-1.25,0,1.25,1.29,1.356,1.375,1.5]
    def surveyed_row(i):
        out=[]
        for j,u in enumerate(us):
            x,z=-439-u,90-u
            if j in (0,1,9,10):
                y=mac(x,z)
            else:
                base=1.1148-.012*u
                y=base+.006 if j in (2,3,7,8) else base
            out.append((x,y,z))
        return out
    mr=surveyed_row(1)
    def interp(a,b,s):return tuple(x+s*(y-x) for x,y in zip(a,b))
    parts=[[],[]]
    for arm,(r1,r2) in enumerate([(er,mr),(mr,wr)]):
        terms={0.,1.}
        for j in (0,10):
            a,b=map(xz,[r1[j],r2[j]])
            edge=line([a,b]); d=math.dist(a,b)
            for g,_ in macro:
                for p in nodes(g.Boundary().Intersection(edge)):
                    s=math.dist(a,p)/d
                    if .00002<s<.99998:terms.add(round(s,10))
            for p in old_samples:
                if edge.Distance(point(p))<1e-7:
                    s=math.dist(a,p)/d
                    if .00002<s<.99998:terms.add(round(s,10))
        stations=[]
        for s in sorted(terms):
            if s in (0.,1.): stations.append(r1 if s==0 else r2); continue
            row=[interp(a,b,s) for a,b in zip(r1,r2)]
            for k in (0,10):
                x,y,z=row[k]
                # The native fade perimeter and retained macro share the source plane;
                # exact captured former fade pins override numerical interpolation.
                height=old_samples.get((f32(x),f32(z)))
                if height is not None: y=height
                else: y=mac(x,z)
                row[k]=(x,y,z)
            stations.append(row)
        parts[arm]=stations
    groups={"new_deck":[],"new_kerbs":[],"new_ties":[]}
    for arm in parts:
        for a,b in pairwise(arm):
            for j in range(10):
                for face in [(a[j],a[j+1],b[j+1]),(a[j],b[j+1],b[j])]:
                    group="new_deck" if j in (4,5) else "new_ties" if j in (0,9) else "new_kerbs"
                    q=orient(tuple(tuple(map(f32,v)) for v in face))
                    if abs(cross(*map(xz,q)))>1e-10:groups[group].append(q)
    for key,faces in groups.items():
        a=sum(abs(cross(*map(xz,t)))*.5 for t in faces)
        assert math.isfinite(a) and a>0
    all_new=[f for fs in groups.values() for f in fs]
    area=sum(abs(cross(*map(xz,t)))*.5 for t in all_new)
    assert abs(area-zone.GetArea())<4e-4
    deck_grade=max(plane(t)[1] for t in groups["new_deck"])
    assert deck_grade<1.51
    kept={}
    for label,arm in old.items():
        kept[label]=[tuple(tuple(map(f32,v)) for v in f[1:]) for part in arm["parts"].values()
                     for f in part["exact_terminal_faces_world_xyz"]
                     if f not in part["exact_fade_faces_world_xyz"]]
    assert all(ring in set(v for t in all_new for v in t) for ring in er+wr)
    print(json.dumps(dict(scope="compact projected replacement only; old holds unchanged and native traversal untested",
          source_sha256=sha256(raw).hexdigest(),faces=groups,retained_terminal_faces=kept,
          retained_macro_nearby=exposed,old_caps=east["caps"]+west["caps"],old_cap_ids=js["cap_ids"],
          candidate_area_m2=area,peak_deck_grade_pct=deck_grade,macro_touched_face_ids=boundary_owners,
          projected_outer_nominal_area_m2=zone.GetArea()),separators=(",",":")))
if __name__=="__main__":main()
