"""W402 common-partition feasibility: dissolve only changed polygons on each original atlas face."""
import argparse
import json
from pathlib import Path

from w402_east_macro_shared_pin_screen import nearest_shared,precise_x,segments,vec
from w402_east_actual_macro_audit import from_xyz,from_xz,f32
from w402_east_mouth_exact_cut import geos_triangulate
from w402_east_macro_once_per_face import make_plane
from w402_lower_extension_screen import polygon,union


def rings(g):
    if g.IsEmpty():return
    if g.GetGeometryName()=="POLYGON":
        for i in range(g.GetGeometryCount()):
            yield [vec(p[:2]) for p in g.GetGeometryRef(i).GetPoints()[:-1]]
    else:
        for p in g:yield from rings(p)


def run(original,mouth):
    logical_cut=union([from_xz(tri) for tri in mouth["exact_macro_cut_triangles_xz"]])
    exterior_segments=[s for ring in rings(logical_cut) for s in segments(ring)]
    total_changed=0
    unchanged=0
    buckets=[]
    crosses={}
    exact_before=[]
    final=[]
    for cell in original["exact_cells"]:
        valid=[poly for poly in cell["original_pre_east_output"] if polygon(from_xyz(poly)).GetArea()>0.]
        subset=[]
        for prior in valid:
            shape=polygon(from_xyz(prior))
            if shape.Intersection(logical_cut).GetArea()>0.:
                subset.append(prior)
            else:
                unchanged+=1
        if not subset:
            continue
        total_changed+=len(subset)
        as_one=union([from_xyz(poly) for poly in subset])
        exact_before+=list(rings(as_one))
        for ring in rings(as_one):
            for a,b in segments(ring):
                for c,d in exterior_segments:
                    p=precise_x(a,b,c,d)
                    if p is not None:crosses.setdefault(p,set()).add(tuple(sorted((a,b))))
        result=as_one.Difference(logical_cut)
        snapped=[]
        if not result.IsEmpty():
            for face in geos_triangulate(result):
                vertices=from_xz(face)
                shape=polygon(vertices)
                if shape.GetArea()>0.:snapped.append(vertices)
        if snapped:final.append(union(snapped))
        buckets.append(dict(cell=cell["cell"],raw_base_faces=cell["original_base_input"],
             inherited_changed_polygon_count=len(subset),dissolved_source_boundary_vertices=sum(len(r) for r in rings(as_one)),
             exact_retained_area_m2=result.GetArea(),rounded_retained_area_m2=union(snapped).GetArea() if snapped else 0.))
    old_groups=union([[(float(p[0]),float(p[1])) for p in ring] for ring in exact_before])
    ideal=old_groups.Difference(logical_cut)
    f32_projection=final[0]
    for other in final[1:]:f32_projection=f32_projection.Union(other)
    feasible=[];blocked=[]
    for p,edges in sorted(crosses.items()):
        n=nearest_shared(p,sorted(edges))
        record={"crossing_xz":list(map(float,p)),"source_edges":[[list(map(float,q)) for q in edge] for edge in sorted(edges)]}
        if n is None:blocked.append(record)
        else:
            record["exact_f32_shared_xz"]=list(map(float,n));feasible.append(record)
    return dict(scope="COALESCED_ORIGINAL_NATIVE_CALLBACKS_PROJECTION_ONLY",affected_callbacks=buckets,
             original_changed_source_polys=total_changed,unchanged_polys_literal=unchanged,
             raw_boundary_crossings=len(crosses),locally_representable=feasible,nonrepresentable=blocked,
             missing_floor_m2=ideal.Difference(f32_projection).GetArea(),extra_floor_m2=f32_projection.Difference(ideal).GetArea(),
             strict_projection=f32_projection.SymDifference(ideal).IsEmpty())


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    cli.add_argument("original",type=Path);cli.add_argument("mouth",type=Path)
    args=cli.parse_args()
    result=run(json.loads(args.original.read_text()),json.loads(args.mouth.read_text()))
    print(json.dumps(result,indent=2))
    raise SystemExit(int(not result["strict_projection"]))
