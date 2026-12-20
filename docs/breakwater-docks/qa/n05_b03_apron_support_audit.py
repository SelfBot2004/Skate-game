"""Compare authored cutter to the actual float32 apron triangle footprint."""
from pathlib import Path
import json
import struct
import subprocess
import sys
from osgeo import ogr
from n05_b03_single_face import poly

QA = Path("docs/breakwater-docks/qa")

def f32(v):
    return struct.unpack("f", struct.pack("f", v))[0]

def xz(v):
    return f32(v[0]), f32(v[2])

def union(faces):
    m = ogr.Geometry(ogr.wkbMultiPolygon)
    for g in faces:
        if g.GetArea():
            assert g.IsValid()
            m.AddGeometry(g)
    u = m.UnionCascaded()
    assert u.IsValid()
    return u

def point(x,z):
    p=ogr.Geometry(ogr.wkbPoint)
    p.AddPoint_2D(x,z)
    return p

def result(data):
    support = []
    centres = []
    for column in data["rows"]:
        for row in column:
            a, b, c, d = map(xz, (row[0][0],row[1][0],row[0][1],row[1][1]))
            for face in ([a,b,c],[b,d,c]):
                support.append(poly(face))
                c32 = tuple(f32(f32(f32(i+j)+k)/3.) for i,j,k in zip(*face))
                c64 = tuple(sum(v)/3. for v in zip(*face))
                centres.append((c32,c64))
    cut = union(poly([(x,z) for x,_,z in slab]) for slab in data["slabs"])
    fitted = union(support)
    added, removed = fitted.Difference(cut),cut.Difference(fitted)
    witnesses = []
    for pos in ((-195.991169912303,-37.3719237212998),(-195.027603149414,-36.3965911865234)):
        p=point(*pos)
        witnesses.append(dict(xz=pos, in_support=fitted.Intersects(p), distance_support_m=fitted.Distance(p),
                          in_original_cut=cut.Intersects(p),
                          support_faces=sum(g.Intersects(p) for g in support)))
    witness = witnesses[1]
    p = point(*witness["xz"])
    c32,c64 = min(centres,key=lambda pair: point(*pair[0]).Distance(p))
    witness["nearest_float32_centroid_xz"] = c32
    witness["nearest_float32_centroid_distance_m"] = point(*c32).Distance(p)
    witness["same_face_exact_centroid_xz"] = c64
    witness["same_face_exact_centroid_inside_support"] = fitted.Contains(point(*c64))
    assert witnesses[0]["in_support"] is False
    controls = [point(*p) for p in data["controls"]]
    assert not any(fitted.Intersects(p) for p in controls)
    return dict(scope="offline_projected_apron_faces_no_native_replacement", support_face_count=len(support),
                area_added_m2=added.GetArea(),area_retained_m2=removed.GetArea(),protected_controls=len(controls),
                witnesses=witnesses)

if __name__=="__main__":
    raw=subprocess.check_output([sys.executable,str(QA/"plan_n05_b03_curved_apron.py")])
    print(json.dumps(result(json.loads(raw)),indent=2))
