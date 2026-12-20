"""Fit the pinned 2D upper corner against newly captured original planes."""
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


def run(upper_wrap=False):
    capture=json.loads((QA/"n04-va-y04-s81-upper-return-native.json").read_text())
    assert not capture["failures"] and (capture["locked_gate_native_hits"],
           capture["original_held_panel_native_hits"])==(10,12)
    source=[(k,i,f,g) for k,fs in capture["native_triangles"].items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    if upper_wrap:
        wider=json.loads((QA/"n04-va-y04-s81-wider-source-native.json").read_text())
        assert not wider["failures"] and (wider["locked_gate_native_hits"],wider["original_held_panel_native_hits"])==(10,12)
        seen={(k,tuple(map(tuple,f))) for k,_,f,_ in source}
        for k,fs in wider["native_triangles"].items():
            for i,f in enumerate(fs):
                key=(k,tuple(map(tuple,f)))
                if key not in seen and area(g:=polygon([xz(v) for v in f]))>1e-10:
                    source.append((k,i,f,g))
                    seen.add(key)
    else:
        assert not any("TieInCaps" in k for k,_,_,_ in source)
    hard=union(g for k,i,f,g in source if "Footway" in k)
    caps=[g for k,i,f,g in source if "TieInCaps" in k]
    cap=union(caps) if caps else ogr.Geometry(ogr.wkbPolygon)
    # The upper return leaves the old hard walk from a whole native edge pin.
    p=(-79.5826721191406,222.646469116211)
    bend=(-79.77,224.35)
    q=(-80.65,224.35)
    if upper_wrap:
        p=(-79.6128692626953,222.147171020508)
        bend=(-79.82,224.15)
        q=(-80.65,224.15)
    b=(-80.65,p[1])
    ldata=list(segments([p,bend,q],source))
    assert all(s["owner"] for s in ldata)
    outer_to_bottom=list(segments([q,b],source))
    assert all(s["owner"] for s in outer_to_bottom)
    back_y=outer_to_bottom[-1]["height_m"][1]
    middle=next(r for r in json.loads((QA/"n04-va-y04-s81-wider-lateral.json").read_text())["trials"]
                if r["rim_x"]==-80.65)
    seam_front=[p[0],ldata[0]["height_m"][0],p[1]]
    seam_back=[b[0],back_y,b[1]]
    assert any(f==seam_front and r==seam_back for f,r in zip(middle["front"],middle["back"]))

    locked=[]
    def append(coord,y):
        coord=tuple(coord)
        if not locked or (math.dist(locked[-1][0],coord)>2e-7 and not np.array_equal(
                np.asarray(locked[-1][0],dtype=np.float32),np.asarray(coord,dtype=np.float32))):
            locked.append((coord,y))
    for s in ldata:
        append(s["start"],s["height_m"][0])
    macro_segments=outer_to_bottom
    lock_void=sum(s["length_m"] for s in macro_segments if not s["owner"])
    for s in macro_segments:
        if not s["owner"]:
            continue
        append(s["start"],s["height_m"][0])
        append(s["end"],s["height_m"][1])
    append(b,back_y)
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
    report=dict(exact_middle_seam_vertices=[seam_front,seam_back],
                grade_source_perimeter_max_percent=max(v["slope_percent"] for v in ldata+outer_to_bottom),
                unsupported_original_area_under_draft_m2=area(shape.Difference(support)),
                float32_degenerate_faces=degenerate,float32_max_2d_gradient_percent=max(ynorms),
                float32_hard_overlap_m2=area(occupied.Intersection(hard)),
                float32_cap_overlap_m2=area(occupied.Intersection(cap)),scope="DRAFT_2D_UPPER_CORNER_NO_NATIVE_JOIN",limit_percent=LIMIT, credit_m=0,
                cap_overlap_m2=cap_overlap,unowned_macro_rim_m=lock_void,hard_overlap_m2=overlap,
                area_m2=area(shape),covered_area_m2=mesh_area,boundary_count=len(locked),
                directional_lower_bound_percent=float(result.fun*100),
                exact_max_2d_gradient_percent=max(slopes),passes_grade=max(slopes)<=LIMIT,
                vertices=[[p[0],float(y),p[1]] for p,y in zip(coords,ys)],triangles=tri,
                steepest_triangle=tri[slopes.index(max(slopes))])
    if upper_wrap:
        assert report["unsupported_original_area_under_draft_m2"]==0. and lock_void==0. and degenerate==0
        assert report["float32_hard_overlap_m2"]==0. and report["float32_cap_overlap_m2"]==0.
        assert max(ynorms)<=LIMIT
        report["scope"]="UPPER_WRAP_PROPOSED_FIT_NOT_NATIVE_TERRAIN_CUT"
        report["non_backtracking_wrap"]=True
    return report


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--upper-wrap",action="store_true")
    print(json.dumps(run(cli.parse_args().upper_wrap),separators=(",",":")))
