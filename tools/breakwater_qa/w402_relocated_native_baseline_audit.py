"""Read-only GDAL audit of the relocated native macro capture, no route acceptance."""
import argparse
import base64
from collections import Counter
import hashlib
import json
from pathlib import Path
import zlib

from osgeo import ogr
from w402_east_actual_macro_audit import f32, from_xyz
from w402_lower_extension_screen import polygon, union


def evaluate(x, z, tri, footprint):
    p=ogr.Geometry(ogr.wkbPoint)
    p.AddPoint_2D(x,z)
    if footprint.Distance(p)!=0.0:
        return None
    a,b,c=tri
    i,j=b[0]-a[0],b[2]-a[2]
    m,n=c[0]-a[0],c[2]-a[2]
    u,v=x-a[0],z-a[2]
    den=i*n-j*m
    if den==0.0:
        raise ValueError('Zero-area original physical face')
    return a[1]+(b[1]-a[1])*(u*n-v*m)/den+(c[1]-a[1])*(i*v-j*u)/den


def audit(source,mouth,previous):
    triangles=[(r['native_face_index'],r['xyz'],polygon(from_xyz(r['xyz']))) for r in source['baseline_macro_native_faces']]
    foot=union([from_xyz(f) for f in mouth['candidate_faces']])
    rings=[]
    for row in mouth['outer_ring']:
        x,y,z=map(f32,row['xyz'])
        hits=[(idx,yy) for idx,face,geom in triangles if (yy:=evaluate(x,z,face,geom)) is not None]
        rings.append(dict(s=row['s'],xyz=[x,y,z],support=hits,delta_mm=[(y-yy)*1000 for _,yy in hits]))
    old_cap_exact=source['original_cap_polygons']==previous['original_cap_polygons']
    probes=source['physical_witnesses']
    return dict(scope='ACTUAL_ORIGINAL_NATIVE_CAPTURE_AND_GDAL_HEIGHT_PROJECTION_ONLY',
        physical_faces=len(triangles),raw_atlas_callbacks=len(source['exact_cells']),
        original_cut_quads=source['original_w402_cut_quads'],original_cap_polygons_exact=old_cap_exact,
        actual_native_ray_owners=dict(Counter(p['actual'].get('owner','MISS') for p in probes)),probes=len(probes),
        projected_macro_candidates=[{'face_index':idx,'mouth_overlap_m2':a} for idx,_,g in triangles if (a:=g.Intersection(foot).GetArea())>0],
        outer_rings=rings,missing_outer_supports=sum(not r['support'] for r in rings),
        max_outer_height_delta_mm=max((abs(val) for r in rings for val in r['delta_mm']),default=None))


def source(path):
    data=json.loads(path.read_text())
    if "payload" not in data:
        return data
    raw=zlib.decompress(base64.b85decode(data["payload"]))
    if len(raw)!=data["bytes"] or hashlib.sha256(raw).hexdigest()!=data["sha256"]:
        raise ValueError("Archived native capture differs from its recorded source digest")
    return json.loads(raw)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('native',type=Path);p.add_argument('mouth',type=Path)
    p.add_argument('--old',type=Path,default=Path('docs/breakwater-docks/qa/w402-east-original-macro-capture.json'))
    a=p.parse_args()
    report=audit(source(a.native),json.loads(a.mouth.read_text()),source(a.old))
    print(json.dumps(report,indent=2))
    raise SystemExit(int(not report['original_cap_polygons_exact'] or report['original_cut_quads']!=62
        or report['missing_outer_supports']>0 or report['probes']!=156
        or report['actual_native_ray_owners']!={'MacroFormationCollision':156}))
