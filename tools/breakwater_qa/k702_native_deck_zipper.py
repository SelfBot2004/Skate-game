"""Stage a packed clear-deck zipper from actual asymmetric old terminal rings."""
import json,math,sys
from hashlib import sha256
from pathlib import Path
from struct import pack,unpack
from osgeo import ogr

def f32(v): return unpack("=f",pack("=f",v))[0]
def pt(p): return tuple(map(f32,p))
def section(rows,x):
    return sorted({pt(p) for q in rows for p in q[1:] if f32(p[0])==x},key=lambda p:p[2])
def lerp(a,b,t):return a+(b-a)*t
def height(r,z):
    for a,b in zip(r,r[1:]):
        if a[2]<=z<=b[2]:return lerp(a[1],b[1],(z-a[2])/(b[2]-a[2]))
    raise AssertionError(z)
def stitch(a,b):
    i=j=0
    while i+1<len(a) or j+1<len(b):
        if i+1<len(a) and (j+1==len(b) or a[i+1][2]<=b[j+1][2]):
            yield (a[i],b[j],a[i+1]);i+=1
        else:
            yield (a[i],b[j],b[j+1]);j+=1
def gdal(p):
    r=ogr.Geometry(ogr.wkbLinearRing)
    for x,_,z in p:r.AddPoint_2D(x,z)
    r.CloseRings()
    out=ogr.Geometry(ogr.wkbPolygon);out.AddGeometry(r)
    return out
def grades(a,b,c):
    ax,ay,az=[v-u for u,v in zip(a,b)]
    bx,by,bz=[v-u for u,v in zip(a,c)]
    d=ax*bz-bx*az
    return abs((ay*bz-by*az)/d),abs((ax*by-bx*ay)/d)

def run(bp,cp):
    braw,craw=Path(bp).read_bytes(),Path(cp).read_bytes()
    basin,corridor=json.loads(braw),json.loads(craw)
    x0=f32(-252.363006591796875);x1=-248.75
    l=list(map(pt,basin["end_hard_deck_vertices_f32"]))
    ring=sorted(map(pt,corridor["literal_pavement_end_vertices_xyz"]),key=lambda p:(p[2],p[1]))
    targets=[340.25,341.125,342.,342.875,343.75]
    r=[]
    for z in targets:
        # There are footings at every station, and raised kerb pins at outer stations.
        choices=[p for p in ring if p[2]==z]
        assert len(choices)==(3 if z in (340.25,343.75) else 2)
        r.append(choices[1])
    assert corridor["existing_endwall_triangles"] == 12
    assert len(l)==3 and len(r)==5 and l[0][2]==r[0][2] and l[-1][2]==r[-1][2]
    common=sorted({p[2] for p in l+r})
    rows=[l]
    for i in range(1,16):
        t=i/16.
        rows.append([pt((lerp(x0,x1,t),lerp(height(l,z),height(r,z),t),z)) for z in common])
    rows.append(r)
    triangles=[f for a,b in zip(rows,rows[1:]) for f in stitch(a,b)]
    vals=[grades(*f) for f in triangles]
    xzs=ogr.Geometry(ogr.wkbMultiPolygon)
    for f in triangles:xzs.AddGeometry(gdal(f))
    merged=xzs.UnionCascaded()
    goal=gdal((l[0],r[0],r[-1],l[-1]))
    assert merged.Difference(goal).IsEmpty() and goal.Difference(merged).IsEmpty()
    assert math.isclose(sum(gdal(f).GetArea() for f in triangles),goal.GetArea(),rel_tol=0.,abs_tol=1.e-12)
    assert len({tuple(sorted(t)) for t in triangles})==len(triangles)
    for seam in (l,r):
        for a,b in zip(seam,seam[1:]):
            assert sum(a in f and b in f for f in triangles)==1
    assert max(math.hypot(*p) for p in vals)<.053
    return dict(scope="binary32 literal deck seam only; no kerb, macro cut, guards, or traversability",
                basin_source_sha256=sha256(braw).hexdigest(),corridor_source_sha256=sha256(craw).hexdigest(),
                basin_pins=l,corridor_pins=r,triangles=len(triangles),vertices_xyz=triangles,
                exact_footprint_m2=goal.GetArea(),max_grade_percent=100*max(math.hypot(*p) for p in vals),
                max_long_cross_percent=[100*max(p[i] for p in vals) for i in range(2)])

if __name__=="__main__":print(json.dumps(run(*sys.argv[1:]),separators=(",",":")))
