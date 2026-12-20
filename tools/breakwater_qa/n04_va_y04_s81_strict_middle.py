"""Fit the middle grade using only original hard-boundary vertices."""
import json
import math

import numpy as np
from scipy.optimize import linprog
from scipy.sparse import lil_matrix
from scipy.spatial import Delaunay

from n04_va_y04_s81_hard_rim import ogr, geometry, points, segments
from n04_va_y04_s81_relocated_rim import LIMIT, QA
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def run():
    capture=json.loads((QA/"n04-va-y04-s81-wider-source-native.json").read_text())
    assert not capture["failures"] and (capture["locked_gate_native_hits"],
           capture["original_held_panel_native_hits"])==(10,12)
    source=[(k,i,f,g) for k,fs in capture["native_triangles"].items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,i,f,g in source if "Footway" in k)
    cap=union(g for k,i,f,g in source if "TieInCaps" in k)
    middle=next(r for r in json.loads((QA/"n04-va-y04-s81-wider-lateral.json").read_text())["trials"]
                if r["rim_x"]==-80.65)
    f0,m0=next((a,b) for a,b in zip(middle["front"],middle["back"]) if abs(a[2]-221.148773193359)<1e-8)
    f1,m1=next((a,b) for a,b in zip(middle["front"],middle["back"]) if abs(a[2]-222.646469116211)<1e-8)
    p,q=xz(f0),xz(m1)
    b=xz(m0)
    macro=list(segments([b,q],source))
    assert all(x["owner"] for x in macro)
    hard_pts={m for m in points(hard.Boundary()) if f0[2]<m[1]<f1[2] and m[0]<-79.0}
    edge=[xz(f1)]+sorted(hard_pts,key=lambda m:-m[1])+[p]
    ldata=list(segments(edge,source))
    assert all(x["owner"] for x in ldata)

    locked=[]
    def append(coord,y):
        coord=tuple(coord)
        if not locked or (math.dist(locked[-1][0],coord)>2e-7 and not np.array_equal(
                np.asarray(locked[-1][0],dtype=np.float32),np.asarray(coord,dtype=np.float32))):
            locked.append((coord,y))
    for s in macro:
        append(s["start"],s["height_m"][0])
    append(q,m1[1])
    append(xz(f1),f1[1])
    # Only original whole endpoints on the hard side. No interpolated
    # mid-edge values that may pack to the other side of the old boundary.
    from n04_va_y04_s81_hard_rim import height
    for coord in edge[1:-1]:
        h=next(f for k,_,f,g in source if "Footway" in k
               and g.Distance(geometry(ogr.wkbPoint,[coord]))<1e-8)
        append(coord,height(h,coord))
    append(p,f0[1])
    lock_void=0.
    coords=[v[0] for v in locked]
    shape=polygon(coords)
    assert shape.IsValid()
    overlap=area(shape.Intersection(hard))
    cap_overlap=area(shape.Intersection(cap))
    assert overlap<1e-11 and cap_overlap<1e-11
    # Use only triangles completely covered by that same pinned plan shape.
    for z in np.arange(p[1],q[1],.055):
        for x in np.arange(b[0],p[0],.055):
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
    support=union(g for _,_,_,g in source)
    return dict(exact_middle_seam_vertices=[f0,m0,f1,m1],
                grade_source_perimeter_max_percent=max(v["slope_percent"] for v in ldata+macro),
                unsupported_original_area_under_draft_m2=area(shape.Difference(support)),
                float32_degenerate_faces=degenerate,float32_max_2d_gradient_percent=max(ynorms),
                float32_hard_overlap_m2=area(occupied.Intersection(hard)),
                float32_cap_overlap_m2=area(occupied.Intersection(cap)),scope="DRAFT_2D_MIDDLE_EXACT_HARD_PINS_NO_NATIVE_JOIN",limit_percent=LIMIT, credit_m=0,
                cap_overlap_m2=cap_overlap,unowned_macro_rim_m=lock_void,hard_overlap_m2=overlap,
                area_m2=area(shape),covered_area_m2=mesh_area,boundary_count=len(locked),
                directional_lower_bound_percent=float(result.fun*100),
                exact_max_2d_gradient_percent=max(slopes),passes_grade=max(slopes)<=LIMIT,
                vertices=[[p[0],float(y),p[1]] for p,y in zip(coords,ys)],triangles=tri,
                steepest_triangle=tri[slopes.index(max(slopes))])


if __name__=="__main__":
    print(json.dumps(run(),separators=(",",":")))
