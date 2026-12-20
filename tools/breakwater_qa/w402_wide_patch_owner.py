"""Literal W402 wide common terrain envelope, exact binary32 owner projection gate."""
import argparse,base64,hashlib,json,math,zlib
from pathlib import Path
from osgeo import ogr
from w402_east_actual_macro_audit import f32,from_xyz
from w402_east_mouth_exact_cut import geos_triangulate
from w402_lower_extension_screen import context,footprint_checks,polygon,union
from w402_wide_patch_perimeter import AFFECTED,area,rings


def difference(a,b):
    return dict(missing_m2=area(a.Difference(b)),extra_m2=area(b.Difference(a)),
                boundaries_exact=a.Boundary().Difference(b.Boundary()).IsEmpty() and
                b.Boundary().Difference(a.Boundary()).IsEmpty())


def run(native,deck,mouth):
    raw=zlib.decompress(base64.b85decode(native['payload']))
    assert len(raw)==native['bytes'] and hashlib.sha256(raw).hexdigest()==native['sha256']
    source=json.loads(raw)
    originals={s['native_face_index']:[tuple(f32(x) for x in p) for p in s['xyz']] for s in source['baseline_macro_native_faces']}
    xy={i:from_xyz(x) for i,x in originals.items()}
    protected=union([p for i,p in xy.items() if i not in AFFECTED])
    original_soft=union([xy[i] for i in AFFECTED])
    cold=lambda keys: union([from_xyz([v['xyz'] for v in f['v']]) for k in keys for f in deck['triangles'][k]])
    shoulders=cold(('SouthTie','SouthKerb'))
    hard=cold(('Pavement',))
    caps=union([c['xz'] for c in source['original_cap_polygons']])
    old_toe=[tuple(f32(x) for x in q['xyz']) for q in mouth['original_cut_outer_ring']]
    exterior=[originals[19074][0],*old_toe,originals[19682][0],originals[19682][2],originals[19678][1],originals[19074][1]]
    outer=polygon(from_xyz(exterior))
    packed=[[[f32(x) for x in p] for p in f] for f in mouth['candidate_faces']]
    new_floor=union([from_xyz(f) for f in packed])
    input_cut=new_floor.Difference(shoulders)
    requested=outer.Difference(input_cut)
    raw_tri=geos_triangulate(requested)
    xzfaces=[[tuple(f32(x) for x in p) for p in t] for t in raw_tri]
    emitted=union(xzfaces)
    y_exterior={(x,z):y for x,y,z in exterior}
    y_grade={}
    for f in packed:
        for x,y,z in f:
            prior=y_grade.setdefault((x,z),y)
            assert y==prior
    unknown=[]
    moved_exterior=[]
    lifts=[]
    for t in xzfaces:
        lifted=[]
        for x,z in t:
            k=(x,z)
            if k in y_grade and k in y_exterior and y_grade[k]!=y_exterior[k]:
                moved_exterior.append([x,z,y_exterior[k],y_grade[k]])
            if k in y_grade:
                lifted.append([x,y_grade[k],z])
            elif k in y_exterior:
                lifted.append([x,y_exterior[k],z])
            else:
                unknown.append([x,z])
        if len(lifted)==3:
            a,b,c=lifted
            x,y,z=[q-p for p,q in zip(a,b)]
            t,v,w=[q-p for p,q in zip(a,c)]
            # Godot add_polygon winding for support, with actual 3D fan threshold.
            cross=(y*w-z*v,z*t-x*w,x*v-y*t)
            if cross[1]>0:lifted.reverse()
            lifts.append((lifted,math.hypot(cross[0],cross[2])/abs(cross[1]),sum(q*q for q in cross)))
    original_loss=original_soft.Difference(outer)
    _,_,_,reservations,land=context()
    reservations.pop('W402LowerFootway')
    near=footprint_checks(outer,[(k,g,g.GetEnvelope()) for k,g in reservations.items()],8.)
    outside_new=outer.Difference(original_soft)
    combined=emitted.Union(input_cut)
    owner_difference=difference(outer,combined)
    terrain_difference=difference(requested,emitted)
    return dict(scope='COMMON_TERRAIN_OWNER_EXACT_PROJECTED_SCREEN_NO_MOUNT',
       exterior_rim_xyz=exterior, exterior_area_m2=area(outer),exterior_valid=bool(outer.IsValid()),
       shoulder_overlap_m2=area(outer.Intersection(shoulders)),hard_overlap_m2=area(outer.Intersection(hard)),
       caps_overlap_m2=area(outer.Intersection(caps)),untouched_macro_overlap_m2=area(outer.Intersection(protected)),
       original_macro_area_lost_m2=area(original_loss),lost_outside_replaced_old_shoulder_m2=area(original_loss.Difference(shoulders)),
       added_soft_area_m2=area(outside_new), new_cut_beyond_perimeter_m2=area(input_cut.Difference(outer)),
       emitted_terrain_faces=len(xzfaces),retained_terrain_comparison=terrain_difference,
       combined_owner_comparison=owner_difference,shared_owner_projected_overlap_m2=area(emitted.Intersection(input_cut)),
       unknown_y_pins=sorted(set(map(tuple,unknown))), conflicting_xyz_at_exterior=sorted(set(map(tuple,moved_exterior))),
       rejected_by_original_native_cutoff=sum(q[2]<=1e-8 for q in lifts),
       max_retained_face_grade_ratio=max((q[1] for q in lifts),default=None),
       guard_count=len(reservations),nearby_reservations=near[:8],on_land=bool(land.Contains(outer)),
       would_be_retained_triangles=[t for t,_,_ in lifts])
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    for k in ('native','deck','mouth'):p.add_argument(k,type=Path)
    a=p.parse_args()
    r=run(*(json.loads(getattr(a,k).read_text()) for k in ('native','deck','mouth')))
    print(json.dumps(r,indent=2))
