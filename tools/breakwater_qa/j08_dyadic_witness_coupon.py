"""Isolate outside witness support via power-of-two source-plane subdivision."""
import json
import sys
from pathlib import Path
from j08_macro_source_cut import area, flatten, ogr, poly, world_float32


def children(t):
    a,b,c=t
    def mid(x,y): return [(u+v)*0.5 for u,v in zip(x,y)]
    ab,bc,ca=mid(a,b),mid(b,c),mid(c,a)
    return ([a,ab,ca],[ab,b,bc],[ca,bc,c],[ab,bc,ca])


def coupon(t, points, cutter, depth=0):
    f=world_float32(t)
    g=poly(flatten(f))
    selected=[p for p in points if g.Intersects(p)]
    if not selected or not area(g):
        return []
    if area(g.Intersection(cutter))==0:
        return [f]
    if depth>=10:
        raise ValueError("cannot protect a witness in ten dyadic levels")
    return [face for child in children(t) for face in coupon(child, selected, cutter, depth+1)]


def run(source, plan, request):
    u=ogr.Geometry(ogr.wkbMultiPolygon)
    for q in request["downstream_cut_quads"]: u.AddGeometry(poly(q))
    cutter=u.UnionCascaded()
    out={}
    for row in source["faces"]:
        oid=row["source_triangle"]
        pts=[]
        for w, req in zip(plan["witnesses"],request["witnesses"],strict=True):
            if w["index"]!=req["index"]: raise ValueError("bad witness pairing")
            if oid in w["before"]:
                p=ogr.Geometry(ogr.wkbPoint)
                x,_,z=req["old"][3]
                p.AddPoint_2D(x,z)
                pts.append(p)
        if pts:
            safe=coupon(row["world"],pts,cutter)
            if not all(any(poly(flatten(t)).Intersects(p) for t in safe) for p in pts):
                raise ValueError(f"dropped witness support {oid}")
            out[str(oid)]={"triangles_world_float32":safe}
    return {"scope":"compact coupon: not full cover or cut approval", "replacements":out}


if __name__=="__main__":
    print(json.dumps(run(*(json.loads(Path(v).read_text()) for v in sys.argv[1:])),indent=2))
