"""Geometry-only packed lateral contraction; immutable original deck and toe."""
import argparse
from math import hypot
import json
from pathlib import Path
import base64
import zlib

from w402_east_actual_macro_audit import f32,from_xyz
from w402_lower_extension_screen import union
from w402_relocated_literal_anchor_screen import AXIS,D,evaluate,su


def run(original,deck,mouth):
    old=lambda ks:union([from_xyz([v['xyz'] for v in t['v']]) for k in ks for t in deck['triangles'][k]])
    protected=old(('Pavement',))
    repair=old(('SouthTie','SouthKerb'))
    frozen=json.loads(zlib.decompress(base64.b85decode(original['payload'])))
    caps=union([r['xz'] for r in frozen['original_cap_polygons']])
    old_east_retained=union([from_xyz(f['xyz']) for f in frozen['baseline_macro_native_faces'] if f['native_face_index'] in [19070,19071,19072,19073]])
    out=[]
    for metres in (.025,.05,.075,.10,.125):
        def transform(p):
            s,u=su((p[0],p[2]))
            # Keep the entire native tie/kerb including its binary32 toe residuals fixed.
            factor=min(1.,max(0.,(-1.5015-u)/(4.5-1.5015)))
            return [f32(p[0]-D[1]*metres*factor),f32(p[1]),f32(p[2]+D[0]*metres*factor)]
        faces=[[transform(p) for p in t] for t in mouth['candidate_faces']]
        pack=union([from_xyz(t) for t in faces])
        def grade(a,b,c):
            x,y,z=[v-u for u,v in zip(a,b)];t,s,d=[v-u for u,v in zip(a,c)]
            return hypot(y*d-z*s,x*s-y*t)/abs(z*t-x*d)
        score=evaluate(original,deck,{'candidate_faces':faces})
        anchors=score['rows']
        out.append(dict(contraction_m=metres,mode='Y_FROZEN_SENSITIVITY_ONLY',faces=len(faces),
                max_grade_ratio=max(grade(*t) for t in faces),pavement_overlap_m2=pack.Intersection(protected).GetArea(),
                old_shoulders_uncovered_m2=repair.Difference(pack).GetArea(),old_caps_overlap_m2=pack.Intersection(caps).GetArea(),
                unchanged_19070_to_19073_overlap_m2=pack.Intersection(old_east_retained).GetArea(),strict_intersections=len(anchors),
                shadow_outer_contacts=sum(r['indices']==[19678] and r['intersection_su'][1]<-4.2 for r in anchors),
                nonlocal_pins_over_125mm=sum(r['distance_m']>.125 for r in anchors)))
    return dict(scope='PACKED_XZ_TAPER_AND_FROZEN_HEIGHT_SENSITIVITY_NOT_NATIVE_WELD',tapers=out)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    for n in ('native','deck','mouth'):p.add_argument(n,type=Path)
    a=p.parse_args()
    print(json.dumps(run(*(json.loads(getattr(a,n).read_text()) for n in ('native','deck','mouth'))),indent=2))
