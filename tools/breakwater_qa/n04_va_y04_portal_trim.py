"""Grade-preserving OGR difference of only old N04 west verge source triangles."""
import argparse
import hashlib
import json
from pathlib import Path

from j17_preflight import polygon
from j19_surface_export import union

DIR = Path("examples/breakwater_r74/n04_va_y04_portals")
WALK = DIR.parent / "n04_va_y04_integrated/closed-path-grade.json"
DATA = DIR / "portal-verge-trim.json"
TRIMMABLE = {"RightFootway", "RightFeather"}


def xz(v):
    return v[0], v[2]


def cross(o, a, b):
    return (a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])


def triangles(poly):
    if poly.IsEmpty() or poly.GetArea() < 1e-10:
        return []
    if poly.GetGeometryName() != "POLYGON":
        return [v for n in range(poly.GetGeometryCount())
                for v in triangles(poly.GetGeometryRef(n))]
    ring = poly.GetGeometryRef(0)
    if ring.GetPointCount() == 4 and poly.GetGeometryCount() == 1:
        return [[tuple(ring.GetPoint(k)[:2]) for k in range(3)]]
    d = poly.DelaunayTriangulation(0., False)
    take = []
    for n in range(d.GetGeometryCount()):
        t = d.GetGeometryRef(n)
        if t.GetArea() > 1e-12 and t.Difference(poly).GetArea() < 1e-10:
            take.extend(triangles(t))
    assert abs(poly.GetArea()-sum(polygon(t).GetArea() for t in take)) < 1e-8
    return take


def bake(text):
    native = json.loads(text)
    assert len(native) == 1008
    walk = json.loads(WALK.read_text())
    ramp_shapes = [polygon([xz(r[0]) for r in rows] + [xz(r[-1]) for r in rows[::-1]])
                   for rows in walk["ramps"]]
    ramps = union(ramp_shapes)
    assert ramps.IsValid()
    trim = {}
    areas = {}
    for i, (kind, native_face) in enumerate(native):
        a, b, c = map(xz, native_face)
        source = polygon([a,b,c])
        cut = source.Intersection(ramps).GetArea()
        if cut < 1e-9:
            continue
        assert kind in TRIMMABLE, (i, kind, cut)
        areas[kind] = areas.get(kind, 0.) + cut
        keep = source.Difference(ramps)
        denom = cross(a,b,c)
        def point(v):
            weights = [cross(v,b,c)/denom,cross(a,v,c)/denom,cross(a,b,v)/denom]
            return [round(v[0],8), round(sum(w*p[1] for w,p in zip(weights,native_face)),8), round(v[1],8)]
        remainder = triangles(keep)
        assert abs(source.GetArea()-cut-sum(polygon(t).GetArea() for t in remainder)) < 1e-8
        trim[str(i)] = [[point(v) for v in t] for t in remainder]
    return dict(scope="ISOLATED_NATIVE_PORTALS_NO_GATE_OR_CROSSING_RELEASE", original_sources_sha256=hashlib.sha256(text.encode()).hexdigest(),
                source_face_count=len(native), modified_source_faces=len(trim),
                trimmed_m2_by_region=areas, old_verge_replacements=trim)


def main():
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    text=json.dumps(bake(a.source.read_text().strip()),separators=(",",":"))+"\n"
    if a.verify:
        assert DATA.read_text() == text
    else:
        DATA.write_text(text)


if __name__=="__main__":
    main()
