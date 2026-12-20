"""Preserve literal J08 witness triangles; audit remaining exact cutter constraints."""
import json
import math
import sys
from fractions import Fraction
from pathlib import Path
from j08_macro_source_cut import area, f32, flatten, ogr, poly, world_float32
from n05_b03_single_face import cdt_wkb, lift

Q=Path("docs/breakwater-docks/qa")
read=lambda p:json.loads(Path(p).read_text())

def union(polys):
    m=ogr.Geometry(ogr.wkbMultiPolygon)
    for p in polys:m.AddGeometry(p)
    return m.UnionCascaded() if m.GetGeometryCount() else m

def polygons(g):
    if g.GetGeometryName()=="POLYGON":
        if not g.IsEmpty(): yield g
    elif g.GetGeometryName() in ("MULTIPOLYGON","GEOMETRYCOLLECTION"):
        for c in g: yield from polygons(c)

def sign(t):
    a,b,c=t
    return (b[0]-a[0])*(c[2]-a[2])-(b[2]-a[2])*(c[0]-a[0])

def run(q,selection):
    source=read(q/"j08-native-macro-source.json")
    req=read(q/"j08-native-macro-request.json")
    cand=read(selection)["faces"]
    cutter=union(poly(t) for t in req["downstream_cut_quads"])
    fixtures=[poly(flatten(f)) for f in cand]
    total_hole=total_excess=total_cutter=total_f32_pair=0.
    all_f32=[]
    pinned=set()
    rows=[]
    constraints={}
    for row in source["faces"]:
        oid=row["source_triangle"]; t=row["world"]
        old=poly(flatten(t))
        if area(old.Intersection(cutter))==0:
            continue
        keep=old.Difference(cutter)
        assigned=[i for i,g in enumerate(fixtures) if area(g.Intersection(old)) and area(g.Difference(old))==0]
        assert not pinned.intersection(assigned), "coupon shared by two old source triangles"
        pinned.update(assigned)
        rim=keep.Difference(union(fixtures[i] for i in assigned)) if assigned else keep
        def point_key(v): return (v[0],v[2])
        pins={point_key(v): v for i in assigned for v in cand[i]}
        emitted=[]
        for chunk in polygons(rim):
            for p in polygons(cdt_wkb(chunk)):
                ring=p.GetGeometryRef(0).GetPoints()[:-1]
                assert len(ring)==3
                f=[pins.get((x,z),lift(t,x,z)) for x,z in ring]
                if sign(f)*sign(t)<0:f.reverse()
                emitted.append(f)
        def shape(f):return poly(flatten(f))
        nominal=union([fixtures[i] for i in assigned]+[shape(f) for f in emitted])
        rounded=[world_float32(f) for f in emitted]
        rp=[shape(f) for f in rounded if sign(f)]
        actual=union([fixtures[i] for i in assigned]+rp)
        row_hole=area(keep.Difference(actual))
        row_excess=area(actual.Difference(keep))
        row_overlap=area(actual.Intersection(cutter))
        rows.append({"ordinal":oid,"pinned":assigned,"new_triangles":len(emitted),
                     "nominal_symdiff_m2":area(keep.SymDifference(nominal)),
                     "float32_hole_m2":row_hole,"float32_excess_m2":row_excess,
                     "float32_overlap_cutter_m2":row_overlap,
                     "float32_degenerate_triangles":len(rounded)-len(rp)})
        total_hole+=row_hole; total_excess+=row_excess; total_cutter+=row_overlap
        all_f32.extend((oid,g) for g in [fixtures[i] for i in assigned]+rp)
        if oid==33082:
            _,cy,_=t[0]
            coords=set()
            for chunk in polygons(keep):
                for j in range(chunk.GetGeometryCount()):
                    coords.update(tuple(v) for v in chunk.GetGeometryRef(j).GetPoints()[:-1])
            for x,z in sorted(coords):
                p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(x,z)
                if cutter.Boundary().Distance(p)>1e-10:continue
                d=Fraction(z)-330-(Fraction(x)+85)
                ey=Fraction(cy)+Fraction(174483,2**26)*d
                if f32(x)!=x or f32(z)!=z or Fraction(f32(float(ey)))!=ey:
                    constraints[(x,z)]={"xz":[x,z],"exact_lattice_z_minus_x_m":float(d),
                       "xz_float32":f32(x)==x and f32(z)==z,
                       "exact_source_height_float32":Fraction(f32(float(ey)))==ey,
                       "nearest_exact_plane_lattice_line_distance_m":float(abs(d-round(d)))/math.sqrt(2)}
    assert len(pinned)==len(cand)
    total_f32_pair=sum(area(a.Intersection(b)) for n,(_,a) in enumerate(all_f32) for _,b in all_f32[n+1:])
    return {"changed_source_faces":len(rows),"pinned_literal_coupons":len(pinned),"rows":rows,
            "nominal_max_symdiff_m2":max(r["nominal_symdiff_m2"] for r in rows),
            "float32_hole_m2":total_hole,"float32_excess_m2":total_excess,
            "float32_overlap_cutter_m2":total_cutter,"float32_pair_overlap_m2":total_f32_pair,
            "face33082_fixed_boundary_incompatible_vertices":list(constraints.values()),
            "status":"OFFLINE_REJECTED_PENDING_SHARED_BOUNDED_CONFORMING_PARTITION"}

if __name__=="__main__": print(json.dumps(run(Q,sys.argv[1]),indent=2))
