"""Plan-only common owner footprint for relocated W402 (no clipping of individual atlas faces)."""
import argparse,base64,hashlib,json,zlib
from pathlib import Path
from osgeo import ogr
from w402_east_actual_macro_audit import f32,from_xyz
from w402_lower_extension_screen import polygon,union

AFFECTED=(19074,19075,19678,19679,19680,19681,19682)
PROTECTED=(19070,19071,19072,19073)
def rings(g):
    if g.IsEmpty():return
    if g.GetGeometryName()=='POLYGON':
        for k in range(g.GetGeometryCount()):yield [tuple(p[:2]) for p in g.GetGeometryRef(k).GetPoints()[:-1]]
    elif g.GetGeometryName() in ('MULTIPOLYGON','GEOMETRYCOLLECTION'):
        for p in g: yield from rings(p)
def area(g):
    return g.GetArea() if not g.IsEmpty() and g.GetDimension()==2 else 0.
def run(native,deck,mouth):
    raw=zlib.decompress(base64.b85decode(native['payload']))
    assert len(raw)==native['bytes'] and hashlib.sha256(raw).hexdigest()==native['sha256']
    data=json.loads(raw)
    faces={f['native_face_index']:from_xyz(f['xyz']) for f in data['baseline_macro_native_faces']}
    old=union([from_xyz([v['xyz'] for v in t['v']]) for k in ('SouthTie','SouthKerb') for t in deck['triangles'][k]])
    hard=union([from_xyz([v['xyz'] for v in t['v']]) for t in deck['triangles']['Pavement']])
    caps=union([r['xz'] for r in data['original_cap_polygons']])
    retain=union([v for k,v in faces.items() if k not in AFFECTED])
    obs=[row['xz'] for row in data['physical_witnesses']]
    future=union([from_xyz(f) for f in mouth['candidate_faces']])
    cut=future.Difference(old)
    base=union([faces[k] for k in AFFECTED])
    result=[]
    for tag,g in [('just_seven',base),('author_union_with_mouth_exterior',base.Union(cut)),
                  ('author_union_with_mouth_repair',base.Union(future))]:
        rs=list(rings(g))
        nonlit=sorted(set((x,z) for r in rs for x,z in r if x!=f32(x) or z!=f32(z)))
        remaining=g.Difference(cut)
        def hit(p):
            q=ogr.Geometry(ogr.wkbPoint);q.AddPoint_2D(*p);return g.Distance(q)==0.
        result.append(dict(name=tag, area_m2=area(g), bounds=g.GetEnvelope(), rings=len(rs), rim_vertices=sum(map(len,rs)),
           nonliteral_rim_vertices=nonlit,nonliteral_common_retained_vertices=sorted(set((x,z) for r in rings(remaining) for x,z in r if x!=f32(x) or z!=f32(z))),
           uncovered_cutter_m2=area(cut.Difference(g)), over_existing_physical_patch_m2=area(g.Difference(base)),
           original_shoulder_intersection_m2=area(old.Intersection(g)), original_pavement_intersection_m2=area(hard.Intersection(g)),
           both_caps_intersection_m2=area(caps.Intersection(g)), unchanged_macro_overlap_m2=area(retain.Intersection(g)),
           original_physical_rays_inside=sum(hit(o) for o in obs)))
    return dict(scope='OFFLINE_OUTER_COMMON_PATCH_ENVELOPE_NO_TERRAIN_CHANGE',
                base_indices=AFFECTED, untouched_indices=sorted(set(faces)-set(AFFECTED)),
                projected_macro_cut_area_m2=area(cut), rows=result)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    for k in ('native','deck','mouth'): p.add_argument(k,type=Path)
    a=p.parse_args()
    print(json.dumps(run(*(json.loads(getattr(a,k).read_text()) for k in ('native','deck','mouth'))),indent=2))
