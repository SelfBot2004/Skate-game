"""Create a diagnostic J19 carriageway-only retriangulation and audit its drift."""
import argparse
import copy
import hashlib
import json
import math
from collections import Counter, defaultdict
from pathlib import Path
from osgeo import ogr

SURFACE = Path("examples/breakwater_r74/j19_shared/j19-surface.json")
STEP = .32
MAX_DRIFT_M = .00075

def key(p):
    return round(p[0]/STEP), round(p[2]/STEP)

def on_grid(p):
    a,b = key(p)
    return abs(p[0]-a*STEP)<1e-7 and abs(p[2]-b*STEP)<1e-7

def xy(p):
    return p[0], p[2]

def eps(a,b,c):
    return (b[0]-a[0])*(c[2]-a[2])-(b[2]-a[2])*(c[0]-a[0])

def poly(t):
    r = ogr.Geometry(ogr.wkbLinearRing)
    for p in (*t,t[0]):
        r.AddPoint_2D(*xy(p))
    out = ogr.Geometry(ogr.wkbPolygon)
    out.AddGeometry(r)
    return out

def interpolate(t,x,z):
    a,b,c = t
    numerator = eps(a,b,c)
    r = ((x-a[0])*(c[2]-a[2])-(z-a[2])*(c[0]-a[0]))/numerator
    s = ((b[0]-a[0])*(z-a[2])-(b[2]-a[2])*(x-a[0]))/numerator
    return a[1] + r*(b[1]-a[1]) + s*(c[1]-a[1])

def overlap_vertices(g):
    if g.IsEmpty() or g.GetDimension()!=2:
        return
    if g.GetGeometryName()=="POLYGON":
        yield from g.GetGeometryRef(0).GetPoints()
    else:
        for other in g:
            yield from overlap_vertices(other)

def compare(old,new):
    old_polys = [poly(t) for t in old]
    new_polys = [poly(t) for t in new]
    worst = 0.
    # Triangle intersections carry all extrema of the piecewise-linear height
    # difference; no sampling fudge and no change of grade at shared vertices.
    for a,pa in zip(old,old_polys):
        for b,pb in zip(new,new_polys):
            if not pa.Intersects(pb): continue
            for x,z in overlap_vertices(pa.Intersection(pb)):
                worst=max(worst,abs(interpolate(a,x,z)-interpolate(b,x,z)))
    old_area=sum(abs(eps(*t))*.5 for t in old)
    new_area=sum(abs(eps(*t))*.5 for t in new)
    if abs(old_area-new_area)>1e-9:
        raise ValueError("Changed projected footprint while retriangulating")
    return worst

def perimeter(tris):
    pairs = Counter(tuple(sorted((face[i],face[(i+1)%3]))) for face in tris for i in range(3))
    return sorted(x for x,c in pairs.items() if c==1)

def orient(*pts):
    return pts if eps(*pts)>0 else (pts[0],pts[2],pts[1])

def build(source,block,drift_limit=MAX_DRIFT_M):
    data = copy.deepcopy(source)
    v = [tuple(p) for p in data["regions"]["Carriageway"]["vertices"]]
    tris = list(zip(v[::3],v[1::3],v[2::3]))
    cells = defaultdict(list)
    points = {}
    for i,t in enumerate(tris):
        if not all(map(on_grid,t)):
            continue
        coords = [key(p) for p in t]
        x,z = min(a for a,_ in coords), min(b for _,b in coords)
        if max(a for a,_ in coords)!=x+1 or max(b for _,b in coords)!=z+1:
            continue
        if not math.isclose(abs(eps(*t)),STEP**2,abs_tol=2e-9):
            continue
        cells[x,z].append(i)
        for k,p in zip(coords,t):
            if k in points and points[k]!=p: raise ValueError("Nonwelded on-grid node")
            points[k]=p
    default = list(tris)
    replaced = {}
    omitted = set()
    drifts = []
    rejected = 0
    for x,z in sorted(cells):
        if block != 1 and (x%block or z%block): continue
        group = [(x+i,z+j) for i in range(block) for j in range(block)]
        if not all(len(cells[g])==2 for g in group): continue
        ids = sorted(i for g in group for i in cells[g])
        old = [tris[i] for i in ids]
        if block==1:
            a,b,c,d = [points[k] for k in [(x,z),(x+1,z),(x+1,z+1),(x,z+1)]]
            new = [orient(a,b,d),orient(b,c,d)]
            if set(frozenset(t) for t in old)==set(frozenset(t) for t in new): continue
        else:
            loop = ([(x+i,z) for i in range(block)] + [(x+block,z+i) for i in range(block)] +
                    [(x+block-i,z+block) for i in range(block)] + [(x,z+block-i) for i in range(block)])
            center = points[x+block//2,z+block//2]
            bp = [points[k] for k in loop]
            new = [orient(center,a,b) for a,b in zip(bp,bp[1:]+bp[:1])]
        if perimeter(old)!=perimeter(new): raise ValueError("Changed a retained interface edge")
        worst = compare(old,new)
        if worst>drift_limit:
            rejected+=1
            continue
        drifts.append(worst)
        replaced[ids[0]]=new
        omitted.update(ids[1:])
    after=[]
    for i,tri in enumerate(default):
        if i in omitted: continue
        after.extend(replaced.get(i,[tri]))
    assert perimeter(tris)==perimeter(after)
    if not replaced:
        raise ValueError("No valid, geometry-preserving candidate swaps")
    v=[p for t in after for p in t]
    data["regions"]["Carriageway"]["vertices"]=v
    diag={"change":"local Carriageway-only diagnostic; exact closed perimeter and all markers retained",
          "variant":"opposite lattice diagonals" if block==1 else f"{block}x{block} lattice grouped perimeter fan",
          "replaced_blocks":len(replaced),"rejected_over_limit_blocks":rejected,
          "max_exact_surface_drift_mm":1000.*max(drifts),"hard_drift_limit_mm":1000.*drift_limit,
          "edge_set_exact":True,"boundary_edges":len(perimeter(after)),
          "baseline_triangles":len(tris),"candidate_triangles":len(after)}
    return data,diag

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--block",type=int,choices=[1,4,6],default=1)
    p.add_argument("--input",type=Path,default=SURFACE)
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    raw=a.input.read_bytes()
    output,evidence=build(json.loads(raw),a.block)
    blob=(json.dumps(output,separators=(",",":"),sort_keys=True)+"\n").encode()
    a.output.write_bytes(blob)
    evidence["original_sha256"]=hashlib.sha256(raw).hexdigest()
    evidence["candidate_sha256"]=hashlib.sha256(blob).hexdigest()
    print(json.dumps(evidence,indent=2))
