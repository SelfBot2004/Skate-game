"""Native macro XZ coverage and exact packed segment feasibility, no terrain edits."""
import argparse
from fractions import Fraction
from itertools import pairwise
import json
from pathlib import Path
import struct

from osgeo import ogr
from e03_west_footprint import union
from j16_p71d_captured_partition import audit
from next_road_spans import polygon


def f32(n):
    return struct.unpack('<f',struct.pack('<f',float(n)))[0]


def packed(p):
    return tuple(f32(v) for v in p[:2])


def intersect(a,b,c,d):
    a,b,c,d=(tuple(map(Fraction,p)) for p in (a,b,c,d))
    def sub(p,q): return (p[0]-q[0],p[1]-q[1])
    def cross(p,q): return p[0]*q[1]-p[1]*q[0]
    r,s=sub(b,a),sub(d,c)
    det=cross(r,s)
    if not det:
        return None
    off=sub(c,a)
    t,u=cross(off,s)/det,cross(off,r)/det
    if 0<=t<=1 and 0<=u<=1:
        return (a[0]+t*r[0],a[1]+t*r[1])
    return None


def nominal_prefix(original):
    _,info=audit(original)
    parts=[ogr.CreateGeometryFromWkt(w) for w in info['macro_prefix_once_wkt']]
    nominal=parts[0].Union(parts[1])
    assert nominal.IsValid() and nominal.GetGeometryName()=='POLYGON'
    return nominal


def ring(original):
    geom=nominal_prefix(original)
    lo,hi,low,high=geom.GetEnvelope()
    return dict(bounds_xz=[lo,low,hi,high],plan_ring_xz=geom.GetGeometryRef(0).GetPoints(),plan_m2=geom.GetArea())


def area(geom):
    return geom.GetArea() if geom.GetDimension()==2 else 0.


def screen(capture,original):
    assert capture['old_cap_valid'] and capture['source_shape_total_triangles']>=len(capture['faces'])
    points=[packed(v) for v in nominal_prefix(original).GetGeometryRef(0).GetPoints()]
    prefix=polygon(points[:-1])
    assert prefix.IsValid()
    hold=polygon([packed(p) for p in capture['old_cap_footprint_xz']])
    assert area(hold.Intersection(prefix))==0
    source=[]
    for row in capture['faces']:
        ring=[packed((x,z)) for x,y,z in row['world']]
        geom=polygon(ring)
        assert geom.IsValid() and geom.GetArea()>0
        overlap=area(geom.Intersection(prefix))
        if overlap>0:
            source.append((row['id'],ring,overlap))
    coverage=union([ring for _,ring,_ in source])
    crosses=set()
    for _,ring,_ in source:
        for a,b in pairwise(ring+ring[:1]):
            for c,d in pairwise(points):
                p=intersect(a,b,c,d)
                if p is not None:
                    crosses.add(p)
    nonpacked=[p for p in crosses if any(Fraction(f32(c))!=c for c in p)]
    return dict(scope="actual macro source with packed candidate plan; native replacement not approved",
                prefix_area_m2=prefix.GetArea(),affected_native_macro_face_count=len(source),
                uncovered_old_macro_plan_area_m2=prefix.Difference(coverage).GetArea(),
                original_projected_macro_area_sum_residual_m2=sum(a for _,_,a in source)-area(coverage.Intersection(prefix)),
                positive_overlap_by_face_m2={str(k):a for k,_,a in source},
                exact_source_prefix_intersections=len(crosses),
                intersections_not_exact_world_float32=len(nonpacked),
                cap_clearance_m=prefix.Distance(hold),captured_native_macro_faces=len(capture['faces']))


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('capture',type=Path)
    p.add_argument('original',type=Path)
    p.add_argument('--emit-ring',action='store_true')
    a=p.parse_args()
    original=json.loads(a.original.read_text())
    if a.emit_ring:
        print(json.dumps(ring(original),separators=(',',':')))
    else:
        print(json.dumps(screen(json.loads(a.capture.read_text()),original),indent=2))
