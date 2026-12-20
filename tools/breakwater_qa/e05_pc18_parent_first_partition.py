#!/usr/bin/env python3
"""Clip the PC18 common footprint without assigning a source facet twice."""
import json
from pathlib import Path
from struct import pack, unpack

from osgeo import ogr

from e05_pc18_approach_grade import R, make, grad
from e05_pc18_ownership_screen import taper_form
from east_link_reservations import guards
from next_road_spans import get, polygon

QA = Path("docs/breakwater-docks/qa")
AREA_CHECK = 1e-10


def polygons(g):
    name = g.GetGeometryName()
    if g.IsEmpty():
        return
    if name == "POLYGON":
        yield g.Clone()
    elif name in {"MULTIPOLYGON", "GEOMETRYCOLLECTION"}:
        for i in range(g.GetGeometryCount()):
            yield from polygons(g.GetGeometryRef(i))


def union(gs):
    m = ogr.Geometry(ogr.wkbMultiPolygon)
    for g in gs:
        for p in polygons(g):
            m.AddGeometry(p)
    return m.UnionCascaded() if m.GetGeometryCount() else m


def f32(x):
    return unpack("<f", pack("<f", x))[0]


def lift(tri, x, z):
    a, b, c = tri
    den = (b[0]-a[0])*(c[1]-a[1]) - (b[1]-a[1])*(c[0]-a[0])
    v = ((x-a[0])*(c[1]-a[1]) - (z-a[1])*(c[0]-a[0])) / den
    w = ((b[0]-a[0])*(z-a[1]) - (b[1]-a[1])*(x-a[0])) / den
    return a[2]+v*(b[2]-a[2])+w*(c[2]-a[2]), max(0.,-v,-w,v+w-1.)


def screen():
    tracks = json.loads((QA / "e05-pc18-approach-bounds.json").read_text())["sides"]["negative"]["tracks"]
    rows = [[make(t,.1)(j*.01) for j in range(159)] for t in tracks]
    model = polygon([r[0][:2] for r in rows]+[r[-1][:2] for r in rows[::-1]])
    outside = model.Difference(taper_form(R,31.,48.505,44.233,.39,-1))
    hold = guards("E05",get("R7_2_Traffic_and_Detail_Register.json"))
    pc07 = union([outside.Intersection(hold["K3-07"])])
    pc08 = union([outside.Intersection(hold["K3-08"])])
    expected = (union([pc07.Difference(pc08)]), union([pc07.Intersection(pc08)]))
    results = ([],[])
    packed_heights = {}
    samples = 0
    max_residual = max_grade = 0.
    low, high = float("inf"), float("-inf")
    tested_facets = 0
    min_x,max_x,min_z,max_z=pc07.GetEnvelope()
    for arow,brow in zip(rows,rows[1:]):
        for j in range(158):
            a,b,c,d = arow[j],arow[j+1],brow[j],brow[j+1]
            for tri in ((a,b,c),(b,d,c)):
                tested_facets += 1
                xs,zs,_=zip(*tri)
                if max(xs)<min_x or min(xs)>max_x or max(zs)<min_z or min(zs)>max_z:
                    continue
                g = polygon([q[:2] for q in tri])
                if not g.Intersects(pc07):
                    continue
                parent = union([g.Intersection(pc07)])
                if parent.IsEmpty():
                    continue
                triple = union([parent.Intersection(pc08)])
                double = union([parent.Difference(triple)]) if not triple.IsEmpty() else parent
                assert abs(parent.GetArea()-double.GetArea()-triple.GetArea()) <= AREA_CHECK
                assert double.Intersection(triple).GetArea() <= AREA_CHECK
                for i, fragment in enumerate((double,triple)):
                    if fragment.IsEmpty():
                        continue
                    assert fragment.Difference(g).GetArea() <= AREA_CHECK
                    assert fragment.Difference(expected[i]).GetArea() <= AREA_CHECK
                    results[i].append(fragment)
                    max_grade = max(max_grade,grad(*tri)[0])
                    for p in polygons(fragment):
                        for k in range(p.GetGeometryCount()):
                            for x,z,*_ in p.GetGeometryRef(k).GetPoints()[:-1]:
                                y, err = lift(tri,x,z)
                                max_residual = max(max_residual,err)
                                low,high=min(low,y),max(high,y)
                                samples += 1
                                key=(f32(x),f32(z))
                                height=f32(y)
                                assert packed_heights.setdefault(key,height) == height
    out = {}
    for i,name in enumerate(("K3-07+18","K3-07+08+18")):
        actual = union(results[i])
        spill = actual.Difference(expected[i]).GetArea()
        missing = expected[i].Difference(actual).GetArea()
        areas = sum(r.GetArea() for r in results[i])
        assert spill <= AREA_CHECK and missing <= AREA_CHECK and abs(areas-actual.GetArea()) <= AREA_CHECK
        out[name] = dict(facets=len(results[i]),union_m2=actual.GetArea(),target_m2=expected[i].GetArea(),
                         spill_m2=spill,missing_m2=missing)
    assert tested_facets == 22120 and max_residual < 1e-9 and max_grade <= .053
    return dict(scope="Source-plane ownership polygons only, no emitted native collision",
                source_facets=tested_facets, fragments=out, vertex_samples=samples, packed_vertex_keys=len(packed_heights),
                packed_height_conflicts=0, source_max_grade=max_grade, height_range_m=[low,high],
                max_simplex_residual=max_residual)


if __name__ == "__main__":
    print(json.dumps(screen(),indent=2))
