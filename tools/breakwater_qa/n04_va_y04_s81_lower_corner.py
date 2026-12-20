"""Fit a 2D bounded grade corner behind the source-locked N04 diagonal."""
import argparse
import json
import math

import numpy as np
from scipy.optimize import linprog
from scipy.sparse import lil_matrix
from scipy.spatial import Delaunay

from n04_va_y04_s81_hard_rim import ogr, geometry, points, segments
from n04_va_y04_s81_relocated_rim import LIMIT, QA
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def run(strict=False, bypass=False):
    capture=json.loads((QA/"n04-va-y04-s81-wider-source-native.json").read_text())
    assert not capture["failures"] and (capture["locked_gate_native_hits"],
           capture["original_held_panel_native_hits"])==(10,12)
    source=[(k,i,f,g) for k,fs in capture["native_triangles"].items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,i,f,g in source if "Footway" in k)
    cap=union(g for k,i,f,g in source if "TieInCaps" in k)
    lock=json.loads((QA/"n04-va-y04-s81-diagonal-locks.json").read_text())["lower_z"]["best"]
    draft=next(r for r in json.loads((QA/"n04-va-y04-s81-wider-lateral.json").read_text())["trials"]
               if r["rim_x"]==-80.65)
    idx=next(i for i,v in enumerate(draft["front"]) if v[2]>(221.14 if strict else 221.))
    front,back=draft["front"][idx],draft["back"][idx]
    p,q=tuple(lock["hard"]),tuple(lock["macro"])
    a,b=xz(front),xz(back)
    ldata=lock["segments"]
    if bypass and not strict:
        raise ValueError("the bypass requires the exact native hard pins")
    if strict:
        # A whole native hard-edge side uses only existing shared float32 vertices.
        p=(-79.7033920288086,220.650054931641)
        q=(-80.65,220.01)
        if bypass:
            p=(-79.6882247924805,220.900741577148)
            q=(-80.65,220.21)
        ldata=list(segments([p,q],source))
        assert all(item["owner"] for item in ldata)
        assert geometry(ogr.wkbLineString,[p,q]).Intersection(cap).IsEmpty()

    locked=[]
    def append(coord,y):
        coord=tuple(coord)
        if not locked or (math.dist(locked[-1][0],coord)>2e-7 and not np.array_equal(
                np.asarray(locked[-1][0],dtype=np.float32),np.asarray(coord,dtype=np.float32))):
            locked.append((coord,y))
    for s in ldata:
        append(s["start"],s["height_m"][0])
    macro_segments=list(segments([q,b],source))
    lock_void=sum(s["length_m"] for s in macro_segments if not s["owner"])
    for s in macro_segments:
        if not s["owner"]:
            continue
        append(s["start"],s["height_m"][0])
        append(s["end"],s["height_m"][1])
    append(b,back[1])
    append(a,front[1])
    for s in segments([a,p],source):
        append(s["start"],s["height_m"][0])
    coords=[v[0] for v in locked]
    shape=polygon(coords)
    assert shape.IsValid()
    overlap=area(shape.Intersection(hard))
    cap_overlap=area(shape.Intersection(cap))
    assert overlap<1e-11 and cap_overlap<1e-11
    # Use only triangles completely covered by that same pinned plan shape.
    for z in np.arange(q[1],a[1],.06):
        for x in np.arange(b[0],p[0],.06):
            pt=geometry(ogr.wkbPoint,[(float(x),float(z))])
            if shape.Contains(pt) and pt.Distance(shape.Boundary())>.032:
                coords.append((float(x),float(z)))
    xy=np.asarray(coords)
    tri=[]
    for f in Delaunay(xy).simplices:
        g=polygon([coords[i] for i in f])
        if g.Area()>1e-10 and area(g.Difference(shape))<1e-11:
            tri.append(f.tolist())
    mesh_area=sum(area(polygon([coords[i] for i in f])) for f in tri)
    assert abs(mesh_area-area(shape))<1e-9,(mesh_area,area(shape))
    dirs=32
    mat=lil_matrix((len(tri)*dirs,len(coords)+1))
    coeff=[]
    for i,f in enumerate(tri):
        m=np.linalg.inv(np.column_stack((xy[f]-xy[f[0]],np.ones(3))))[:2,:]
        coeff.append(m)
        for j in range(dirs):
            theta=2*math.pi*j/dirs
            mat[i*dirs+j,f]=(math.cos(theta)*m[0]+math.sin(theta)*m[1])
            mat[i*dirs+j,-1]=-1.
    obj=np.zeros(len(coords)+1); obj[-1]=1.
    heights=[(y,y) for _,y in locked]
    result=linprog(obj,A_ub=mat.tocsr(),b_ub=np.zeros(mat.shape[0]),
                   bounds=heights+[(None,None)]*(len(coords)-len(locked))+[(0,None)],method="highs")
    assert result.success
    ys=result.x[:-1]
    slopes=[100*float(np.linalg.norm(m@ys[f])) for m,f in zip(coeff,tri)]
    xyz=np.column_stack((xy[:,0],ys,xy[:,1]))
    packed=np.asarray(xyz,dtype=np.float32).astype(float)
    projected=[]
    ynorms=[]
    degenerate=0
    for f in tri:
        ar=packed[f]
        m=np.column_stack((ar[:,[0,2]]-ar[0,[0,2]],np.ones(3)))
        if abs(np.linalg.det(m))<1e-12:
            degenerate+=1
        else:
            ynorms.append(100*float(np.linalg.norm(np.linalg.solve(m,ar[:,1])[:2])))
            projected.append(polygon([xz(v) for v in ar]))
    occupied=union(projected)
    return dict(float32_degenerate_faces=degenerate,float32_max_2d_gradient_percent=max(ynorms),
                float32_hard_overlap_m2=area(occupied.Intersection(hard)),
                float32_cap_overlap_m2=area(occupied.Intersection(cap)),scope="DRAFT_2D_LOWER_CORNER_NO_NATIVE_JOIN",limit_percent=LIMIT, credit_m=0,
                cap_overlap_m2=cap_overlap,unowned_macro_rim_m=lock_void,hard_overlap_m2=overlap,
                area_m2=area(shape),covered_area_m2=mesh_area,boundary_count=len(locked),
                directional_lower_bound_percent=float(result.fun*100),
                exact_max_2d_gradient_percent=max(slopes),passes_grade=max(slopes)<=LIMIT,
                vertices=[[p[0],float(y),p[1]] for p,y in zip(coords,ys)],triangles=tri,
                steepest_triangle=tri[slopes.index(max(slopes))])


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--native-hard-pins",action="store_true")
    p.add_argument("--bypass-original-crack",action="store_true")
    args=p.parse_args()
    print(json.dumps(run(args.native_hard_pins,args.bypass_original_crack),indent=2))
