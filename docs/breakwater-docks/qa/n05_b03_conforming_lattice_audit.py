"""Exact float32 seam lattice checks, without changing either support mesh."""
from fractions import Fraction
import itertools
import json
import math
import sys

from n05_b03_apron_support_audit import f32, point, poly, union, xz


def nearest(p, a, b):
    ab = [y-x for x,y in zip(a,b)]
    dx = [y-x for x,y in zip(a,p)]
    t = max(0., min(1., sum(u*v for u,v in zip(ab,dx))/sum(u*u for u in ab)))
    q = [u+t*v for u,v in zip(a,ab)]
    return math.dist(p,q), q


def polygons(g):
    if g.GetGeometryName() == "POLYGON":
        yield g
    else:
        for i in range(g.GetGeometryCount()):
            yield from polygons(g.GetGeometryRef(i))


def edges(g):
    for p in polygons(g):
        for i in range(p.GetGeometryCount()):
            ring=p.GetGeometryRef(i)
            coords=[ring.GetPoint(j)[:2] for j in range(ring.GetPointCount())]
            yield from ((a,b) for a,b in zip(coords,coords[1:]) if a!=b)


def exact_edge_lattice(a,b):
    # The local X values all have exponent 7, Z exponent 5, so the lattice spacings
    # are 2^-16 and 2^-18 respectively.
    def fixed(p):
        ix,iz=(Fraction(v)*(1<<bits) for v,bits in zip(p,(16,18)))
        if ix.denominator!=1 or iz.denominator!=1:
            return None
        return int(ix),int(iz)
    f,g=fixed(a),fixed(b)
    if f is None or g is None:
        return None
    return math.gcd(abs(f[0]-g[0]),abs(f[1]-g[1]))-1


def common_notch(apron, witness, a, b, q):
    """One common lattice vertex for both sides, selected without moving controls."""
    nearby=[]
    for dx,dz in itertools.product(range(-8,9),repeat=2):
        vertex=(f32(q[0])+dx*2**-16, f32(q[1])+dz*2**-18)
        if not apron.Contains(point(*vertex)):
            continue
        notch=poly([a,vertex,b])
        if not notch.GetArea() or not notch.Difference(apron).IsEmpty():
            continue
        gap=min(nearest(witness,a,vertex)[0], nearest(witness,vertex,b)[0])
        if gap>=2**-17:
            nearby.append((notch.GetArea(),-gap,vertex))
    if not nearby:
        return None
    _,_,vertex=min(nearby)
    notch=poly([a,vertex,b])
    revised=apron.Difference(notch)
    assert revised.IsValid() and revised.Difference(apron).IsEmpty()
    asserted_gap=revised.Distance(point(*witness))
    assert asserted_gap>=2**-17
    return {"common_float32_vertex":vertex,"transferred_area_m2":notch.GetArea(),
            "new_witness_clearance_m":asserted_gap,
            "new_support_outside_original_m2":revised.Difference(apron).GetArea(),
            "exact_nodes_on_new_segments":[exact_edge_lattice(a,vertex),exact_edge_lattice(vertex,b)]}


def run(plan,faces,probes):
    support=[]
    for col in plan["rows"]:
        for row in col:
            a,b,c,d=map(xz,(row[0][0],row[1][0],row[0][1],row[1][1]))
            support.extend(poly(t) for t in ([a,b,c],[b,d,c]))
    apron=union(support)
    result=[]
    for p in probes:
        p=tuple(map(f32,p))
        d,q,a,b=min((*nearest(p,a,b),a,b) for a,b in edges(apron))
        geom=point(*p)
        sources=[r for r in faces if poly([xz(v) for v in r["vertices"]]).Intersects(geom)]
        exact_rounded=[]
        centre=[f32(x) for x in q]
        for dx,dz in itertools.product(range(-4,5),repeat=2):
            candidate=[centre[0]+dx*2**-16,centre[1]+dz*2**-18]
            cross=(Fraction(b[0])-Fraction(a[0]))*(Fraction(candidate[1])-Fraction(a[1]))-(Fraction(b[1])-Fraction(a[1]))*(Fraction(candidate[0])-Fraction(a[0]))
            if cross==0 and nearest(candidate,a,b)[0]<1e-12:
                exact_rounded.append(candidate)
        result.append(dict(witness_xz=p,clearance_m=d,normal_clearance_f32_cells=d/math.hypot(2**-16,2**-18),
                           nearest=q,segment=[a,b],edge_interior_f32_vertices=exact_edge_lattice(a,b),
                           nearby_exact_grid_nodes=exact_rounded,source_ids=[s["face_index"] for s in sources],
                           candidate_notch=common_notch(apron,p,a,b,q) if d<2**-17 else None,
                           old_source_whole_overlap_m2=[poly([xz(v) for v in s["vertices"]]).Intersection(apron).GetArea() for s in sources]))
    return dict(scope="offline exact lattice; no Godot or acceptance result",witnesses=result)


if __name__=="__main__":
    plan,faces,native=[json.load(open(p,encoding="utf-8")) for p in sys.argv[1:]]
    print(json.dumps(run(plan,faces,[r[0] for r in native["witness_errors"]]),separators=(",",":")))
