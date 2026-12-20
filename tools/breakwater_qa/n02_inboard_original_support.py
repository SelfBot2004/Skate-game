"""Screen exact compact kerb back against original mounted macro faces and caps."""
import argparse
import json
import struct
from fractions import Fraction as Q
from pathlib import Path

from osgeo import ogr
from e03_west_footprint import union
from next_road_spans import line,polygon

def f32(x):
    return struct.unpack("<f",struct.pack("<f",x))[0]

def height(f,pt):
    a,b,c=[tuple(map(Q,p)) for p in f]
    x,z=map(Q,pt)
    u=b[0]-a[0],b[2]-a[2]
    v=c[0]-a[0],c[2]-a[2]
    d=x-a[0],z-a[2]
    cross=lambda u,v:u[0]*v[1]-u[1]*v[0]
    return a[1]+(cross(d,v)*(b[1]-a[1])+cross(u,d)*(c[1]-a[1]))/cross(u,v)

def run(model,source):
    actual=union([[[x,z] for x,_,z in face] for face in model["literal_band_cuts"]])
    caps={}
    for k,c in source["named_old_caps"].items():
        g=polygon([list(map(f32,p)) for p in c["footprint_xz"]])
        caps[k]={"distance_m":actual.Distance(g),"overlap_m2":actual.Intersection(g).GetArea() if actual.Intersects(g) else 0}
    native=[]
    for n,*f in source["native_macro_faces"]:
        f=[list(map(f32,p)) for p in f]
        g=polygon([p[::2] for p in f])
        if g.GetArea()>0:native.append((n,f,g))
    grounds={}
    for tri in model["parts"]["InboardKerbBack"]:
        for x,y,z in tri:
            pt=(x,z);grounds[pt]=min(y,grounds.get(pt,y))
    endpoints=[]
    for pt,yy in sorted(grounds.items()):
        gp=ogr.Geometry(ogr.wkbPoint);gp.AddPoint_2D(*pt)
        owners=[(n,f) for n,f,g in native if g.Intersects(gp)]
        exact={f32(float(height(f,pt))) for n,f in owners}
        if len(exact)!=1:raise ValueError((pt,yy,[n for n,f in owners],exact))
        truth=next(iter(exact))
        endpoints.append({"xz":pt,"emitted_y":yy,"native_face_plane_f32_y":truth,"delta_mm":1000*(yy-truth),"source_ordinals":[n for n,f in owners]})
    native_by_id={n:f for n,f,g in native}
    transitions=[]
    sub=lambda a,b:tuple(x-y for x,y in zip(a,b))
    cross=lambda a,b:a[0]*b[1]-a[1]*b[0]
    for a,b in zip(endpoints,endpoints[1:]):
        if a["source_ordinals"]==b["source_ordinals"]:continue
        i,j=a["source_ordinals"][0],b["source_ordinals"][0]
        faces=native_by_id[i],native_by_id[j]
        edge=[v for v in faces[0] if v in faces[1]]
        assert len(edge)==2
        A,B=(tuple(map(Q,v["xz"])) for v in (a,b))
        C,D=(tuple(map(Q,v[::2])) for v in edge)
        u,v=sub(B,A),sub(D,C)
        t=cross(sub(C,A),v)/cross(u,v)
        assert 0<t<1
        exact=tuple(x+t*y for x,y in zip(A,u))
        transitions.append(dict(source_ordinals=[i,j], at_rim_xz_exact=list(map(str,exact)),
            packed_representable=all(Q(f32(float(t)))==t for t in exact)))
    return {"original_macro_faces":len(native),"source_plane_transitions":transitions,"named_old_caps":caps,"back_endpoints":len(endpoints),
        "literal_height_matches":sum(p["delta_mm"]==0 for p in endpoints),
        "max_anchor_difference_mm":max(abs(p["delta_mm"]) for p in endpoints),"anchor_rows":endpoints,
        "scope":"exact raw original face triangles, not native candidate runtime; endpoint only"}
if __name__=="__main__":
    op=argparse.ArgumentParser(description=__doc__)
    op.add_argument("packed_model",type=Path)
    op.add_argument("original_mount_export",type=Path)
    a=op.parse_args()
    print(json.dumps(run(json.loads(a.packed_model.read_text()),json.loads(a.original_mount_export.read_text())),indent=2,sort_keys=True))
