"""Test exact literal shadow sleeve in the original macro, without opening path."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import zlib
from osgeo import ogr
from w402_east_actual_macro_audit import from_xyz,f32
from w402_east_mouth_exact_cut import geos_triangulate
from w402_lower_extension_screen import polygon,union


def run(native, deck, mouth):
    raw=zlib.decompress(base64.b85decode(native['payload']))
    assert len(raw)==native['bytes'] and hashlib.sha256(raw).hexdigest()==native['sha256']
    capture=json.loads(raw)
    src={f['native_face_index']:[[f32(x) for x in p] for p in f['xyz']] for f in capture['baseline_macro_native_faces']}
    g={k:polygon(from_xyz(v)) for k,v in src.items()}
    tri=[src[19678][1],src[19678][2],src[19682][0]]
    filled=polygon(from_xyz(tri))
    def area(a):
        return 0. if a.IsEmpty() or a.GetDimension()<2 else a.GetArea()
    old=union([from_xyz([v['xyz'] for v in f['v']]) for k in ('SouthTie','SouthKerb','Pavement') for f in deck['triangles'][k]])
    orig_caps=union([r['xz'] for r in json.loads(raw)['original_cap_polygons']])
    floor=union([from_xyz(f) for f in mouth['candidate_faces']])
    cutter=floor.Difference(old)
    u=union([from_xyz(src[k]) for k in (19678,19682)]+[from_xyz(tri)])
    ref=u.Difference(cutter)
    faces=geos_triangulate(ref)
    inp=union([[(f32(x),f32(z)) for x,z in t] for t in faces])
    a,b,c=tri
    p=[v-u for u,v in zip(a,b)];q=[v-u for u,v in zip(a,c)]
    cross2=sum((p[j]*q[k]-p[k]*q[j])**2 for j,k in ((1,2),(2,0),(0,1)))
    observers=[]
    for r in capture['physical_witnesses']:
        point=ogr.Geometry(ogr.wkbPoint)
        point.AddPoint_2D(*r['xz'])
        observers.append((point.Distance(filled), r["s"], r["u"], r["actual"]["face_index"]))
    return dict(original_native_observers=len(observers), closest_original_native_observer=min(observers),
        original_native_observers_in_sleeve=sum(q[0]==0. for q in observers), scope='LITERAL_SHADOW_SLEEVE_OPTIONAL_OFFLINE_NO_PHYSICAL_CHANGE',
        endpoints_xyz=tri,sliver_area_m2=area(filled),overlap_old_deck_and_shoulder_m2=area(filled.Intersection(old)),
        overlap_original_caps_m2=area(filled.Intersection(orig_caps)),
        overlap_any_emitted_original_face_m2=max(area(filled.Intersection(a)) for a in g.values()),
        inside_candidate_mouth_m2=area(filled.Intersection(floor)),outside_candidate_mouth_m2=area(filled.Difference(floor)),
        original_cutoff_cross2=cross2,standalone_native_cutoff_acceptable=cross2>1e-8,
        retriangulated_pair_native_input_triangles=len(faces),retessellation_gap_m2=area(ref.Difference(inp)),
        retessellation_overlap_m2=area(inp.Difference(ref)),retessellation_both_boundaries_exact=(
            ref.Boundary().Difference(inp.Boundary()).IsEmpty() and inp.Boundary().Difference(ref.Boundary()).IsEmpty()))


if __name__=='__main__':
    a=argparse.ArgumentParser(description=__doc__)
    for k in ('native','deck','mouth'):a.add_argument(k,type=Path)
    q=a.parse_args()
    print(json.dumps(run(*(json.loads(getattr(q,k).read_text()) for k in ('native','deck','mouth'))),indent=2))
