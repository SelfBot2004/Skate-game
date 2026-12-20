"""Exact snap feasibility on native original source edges, not a replacement mesh."""
import argparse
import json
import math
import struct
from fractions import Fraction as Q
from pathlib import Path
from w402_east_actual_macro_audit import from_xyz,from_xz
from w402_lower_extension_screen import union

def vec(v):
    return tuple(Q(x) for x in v)

def sub(a,b):
    return a[0]-b[0],a[1]-b[1]

def cross(a,b):
    return a[0]*b[1]-a[1]*b[0]

def segments(r):
    return zip(r,r[1:]+r[:1])

def inside(p,a,b):
    return min(a[0],b[0])<=p[0]<=max(a[0],b[0]) and min(a[1],b[1])<=p[1]<=max(a[1],b[1])

def precise_x(a,b,c,d):
    u=sub(b,a);v=sub(d,c)
    den=cross(u,v)
    if not den:return None
    t=cross(sub(c,a),v)/den
    q=cross(sub(c,a),u)/den
    if 0<t<1 and 0<q<1:
        return a[0]+t*u[0],a[1]+t*u[1]
    return None

def f32(v):
    return struct.unpack('f',struct.pack('f',float(v)))[0]

def neighbors(v):
    bits=struct.unpack('I',struct.pack('f',float(v)))[0]
    return [Q(struct.unpack('f',struct.pack('I',bits+j))[0]) for j in range(-13,14)]

def nearest_shared(points,edges):
    x,z=points
    a,b=edges[0]
    d=sub(b,a)
    candidates=[]
    if d[0]:
        for xx in neighbors(x):
            zz=a[1]+(xx-a[0])*d[1]/d[0]
            if Q(f32(zz))==zz:candidates.append((xx,zz))
    else:
        candidates=[(a[0],zz) for zz in neighbors(z)]
    for p in sorted(candidates,key=lambda p:math.dist(points,p)):
        if all(cross(sub(p,a),sub(b,a))==0 and inside(p,a,b) for a,b in edges):
            return p
    return None

def report(capture,payload):
    polys=payload["exact_macro_cut_triangles_xz"]
    g=union([from_xz(p) for p in polys])
    ring=[vec(x[:2]) for x in g.GetGeometryRef(0).GetPoints()[:-1]]
    source=set()
    for e in capture["exact_cells"]:
        for tri in e["original_pre_east_output"]:
            source.update(tuple(sorted((a,b))) for a,b in segments([vec(x) for x in from_xyz(tri)]) if a!=b)
    crossings={}
    for a,b in segments(ring):
        for c,d in source:
            p=precise_x(a,b,c,d)
            if p is not None:crossings.setdefault(p,set()).add((c,d))
    exact=[]; snapped=[]; blocked=[]
    for p,edges in sorted(crossings.items()):
        raw=[float(x) for x in p]
        if all(Q(f32(x))==x for x in p):
            exact.append(raw)
            continue
        world=nearest_shared(p,sorted(edges))
        m=dict(intersection_xz=raw,source_edges_xz=[[[float(x) for x in q] for q in edge] for edge in sorted(edges)])
        if world is None:
            blocked.append(m)
        else:
            m.update(snapped_xz=list(map(float,world)),distance_m=math.dist(p,world))
            snapped.append(m)
    return dict(scope="FRACTION_EXACT_LOCAL_XZ_SNAP_FEASIBILITY_ONLY", source_edges=len(source),strict_crossing_count=len(crossings),
                already_exact=exact,new_exact_pins=snapped,no_nearby_shared_point=blocked,
                requires_topological_connector_for_blocked=bool(blocked))

if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("original_capture",type=Path)
    cli.add_argument("v3_payload",type=Path)
    args=cli.parse_args()
    print(json.dumps(report(json.loads(args.original_capture.read_text()),json.loads(args.v3_payload.read_text())),indent=2))
