"""Scan disjoint dyadic covers, retaining exact original witness coordinates."""
import json
import sys
from pathlib import Path
from j08_dyadic_witness_coupon import children
from j08_macro_source_cut import area, flatten, ogr, poly, world_float32

Q=Path("docs/breakwater-docks/qa")

def read(n):
    return json.loads((Q / f"j08-native-macro-{n}.json").read_text())

def variants(source, plan, request):
    multi=ogr.Geometry(ogr.wkbMultiPolygon)
    for q in request["downstream_cut_quads"]: multi.AddGeometry(poly(q))
    cut=multi.UnionCascaded()
    pts={}
    for a,b in zip(plan["witnesses"], request["witnesses"], strict=True):
        p=ogr.Geometry(ogr.wkbPoint)
        p.AddPoint_2D(*b["old"][3][::2])
        for i in a["before"]: pts.setdefault(i,[]).append(p)
    for min_depth in range(1,8):
        for rotate in range(3):
            r={}
            for f in source["faces"]:
                i=f["source_triangle"]
                if i not in pts: continue
                def walk(t, points, depth=0):
                    ff=world_float32(t)
                    g=poly(flatten(ff))
                    points=[p for p in points if g.Intersects(p)]
                    if not points or not area(g): return []
                    if depth>=min_depth and not area(g.Intersection(cut)):
                        return [ff[rotate:]+ff[:rotate]]
                    if depth>=10: return []
                    return [m for child in children(t) for m in walk(child,points,depth+1)]
                r[str(i)]={"triangles_world_float32":walk(f["world"],pts[i])}
            yield [f"dyadic_depth{min_depth}_rotation{rotate}",r]


def rotation_mix(options, verdict, request):
    rotations=options[:3]
    ids={w["index"] for w in request["witnesses"]}
    exact={r["variant"]:ids-{w["index"] for w in r["mismatches"]}
           for r in verdict["variants"]}
    points={}
    for w in request["witnesses"]:
        pt=ogr.Geometry(ogr.wkbPoint)
        pt.AddPoint_2D(*w["old"][3][::2])
        points[w["index"]]=pt
    out={}
    for key, record in rotations[0][1].items():
        out[key]={"triangles_world_float32":[]}
        for i,t in enumerate(record["triangles_world_float32"]):
            g=poly(flatten(t))
            support={j for j,p in points.items() if g.Intersects(p)}
            rank=lambda r:len(exact[r[0]] & support)
            best=max(rotations,key=rank)
            out[key]["triangles_world_float32"].append(best[1][key]["triangles_world_float32"][i])
    faces=[poly(flatten(t)) for x in out.values() for t in x["triangles_world_float32"]]
    if any(area(a.Intersection(b)) for i,a in enumerate(faces) for b in faces[i+1:]):
        raise ValueError("mixed witness triangles overlap")
    return [["dyadic_depth1_mixed_rotation",out]]


if __name__=="__main__":
    if len(sys.argv)==1:
        result=list(variants(*(read(k) for k in ("source","plan","request"))))
    else:
        result=rotation_mix(*(json.loads(Path(v).read_text()) for v in sys.argv[1:]),
                            read("request"))
    print(json.dumps(result,separators=(",",":")))
