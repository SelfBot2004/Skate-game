"""Safe source-plane coupons whose float32 vertices are exactly planar."""
import itertools
import json
import random
from fractions import Fraction
from pathlib import Path
from j08_macro_source_cut import area, f32, flatten, ogr, poly

Q=Path("docs/breakwater-docks/qa")

def read(k):
    return json.loads((Q / f"j08-native-{k}.json").read_text())

def options():
    source=next(r["world"] for r in read("macro-source")["faces"] if r["source_triangle"]==33082)
    a,b,c=[[Fraction(x) for x in pt] for pt in source]
    sx=(b[1]-a[1])/(b[0]-a[0])
    sz=(c[1]-a[1])/(c[2]-a[2])
    assert sx==-sz and sz==Fraction(174483,2**26)
    fixture=read("dyadic-bisection-selection")["faces"]
    fixed=[v for i,v in enumerate(fixture) if i not in (3,4)]
    request=read("macro-request")
    m=ogr.Geometry(ogr.wkbMultiPolygon)
    for t in request["downstream_cut_quads"]: m.AddGeometry(poly(t))
    cut=m.UnionCascaded()
    domain=poly(flatten(source)).Difference(cut)
    for t in fixed: domain=domain.Difference(poly(flatten(t)))
    points={}
    for w in request["witnesses"]:
        p=ogr.Geometry(ogr.wkbPoint); p.AddPoint_2D(*w["old"][3][::2])
        points[w["index"]]=p
    def det(p,q,r):
        return (q[0]-p[0])*(r[2]-p[2])-(q[2]-p[2])*(r[0]-p[0])
    pts=[]
    for t in range(-5,6):
        for j in range(81):
            x=a[0]+Fraction(j,16)
            z=a[2]+t+(x-a[0])
            y=a[1]+sz*t
            v=[float(k) for k in (x,y,z)]
            p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(v[0],v[2])
            if not domain.Intersects(p): continue
            assert all(k==f32(k) for k in v)
            pts.append(v)
    out=[]
    for p,q,r in itertools.combinations(pts,3):
        winding=det(p,q,r)
        if not winding: continue
        if winding<0:q,r=r,q
        hits=[]
        for w in (76,77):
            v=[points[w].GetX(),0,points[w].GetY()]
            if min(det(p,q,v),det(q,r,v),det(r,p,v))>0: hits.append(w)
        if not hits:continue
        t=[p,q,r]; g=poly(flatten(t))
        if area(g.Difference(domain)): continue
        if any(g.Intersects(points[w]) for w in points if w not in (76,77)): continue
        for j in range(3): out.append({"face":t[j:]+t[:j],"witnesses":hits})
    return {"lattice_sites":len(pts),"fixed":fixed,"cases":out}

def bounded():
    out=options()
    out["unbounded_case_count"]=len(out["cases"])
    rng=random.Random(33082)
    selected=[]
    for ids in ([76],[77],[76,77]):
        group=[c for c in out["cases"] if c["witnesses"]==ids]
        selected.extend(rng.sample(group,min(len(group),128)))
    out["cases"]=selected
    return out

if __name__=="__main__": print(json.dumps(bounded(),separators=(",",":")))
