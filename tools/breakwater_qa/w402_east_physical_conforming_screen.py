"""Use authoritative emitted Godot atlas faces, not pre-fan clipped polygons."""
import argparse
import hashlib
import json
from pathlib import Path
from w402_east_actual_macro_audit import f32,from_xyz,source_projection
from w402_east_mouth_exact_cut import geos_triangulate
from w402_east_macro_shared_pin_screen import nearest_shared,precise_x,segments,vec
from w402_lower_extension_screen import polygon,union

def chains(g):
    if g.GetGeometryName()=="POLYGON":
        for i in range(g.GetGeometryCount()):
            yield [vec(p[:2]) for p in g.GetGeometryRef(i).GetPoints()][:-1]
    elif not g.IsEmpty():
        for p in g:yield from chains(p)

def run(source,mouth,emit_one=None):
    replaced=source_projection(("SouthTie","SouthKerb"))
    floor=union([from_xyz(face) for face in mouth["candidate_faces"]])
    cut=floor.Difference(replaced)
    physical=[(f["native_face_index"],polygon(from_xyz(f["xyz"]))) for f in source["baseline_macro_native_faces"]]
    impacted={idx:face for idx,face in physical if cut.Intersection(face).GetArea()>0.}
    before=union([from_xyz(f["xyz"]) for f in source["baseline_macro_native_faces"] if f["native_face_index"] in impacted])
    desired=before.Difference(cut)
    triangles=[]
    one_face={}
    groups=[]
    for idx,prior in impacted.items():
        result=prior.Difference(cut)
        if result.IsEmpty():continue
        raw=geos_triangulate(result)
        casts=[[list(p) for p in from_xyz([(x,0.,z) for x,z in tri])] for tri in raw]
        good=[r for r in casts if polygon(r).GetArea()>0.]
        triangles.extend(good)
        own=union(good)
        gap=result.Difference(own)
        over=own.Difference(result)
        strict=gap.IsEmpty() and over.IsEmpty() and result.Boundary().Difference(own.Boundary()).IsEmpty() and own.Boundary().Difference(result.Boundary()).IsEmpty()
        groups.append(dict(index=idx,required_area_m2=result.GetArea(),rounded_native_triangles=len(good),
                           projected_area_below_5e_minus_5_proxy=sum(polygon(tri).GetArea()<=5e-5 for tri in good),
                           exact_gap_m2=gap.GetArea(),exact_overcut_m2=over.GetArea(),strict_same_face_projection=strict))
        if idx==19073 and strict:
            rawface=next(f["xyz"] for f in source["baseline_macro_native_faces"] if f["native_face_index"]==idx)
            aa,bb,cc=rawface
            x,y,z=[v-u for u,v in zip(aa,bb)]
            b,w,d=[v-u for u,v in zip(aa,cc)]
            cross_z=z*b-x*d
            dx=-(y*d-z*w)/cross_z
            dz=-(x*w-y*b)/cross_z
            sx=(bb[0]-aa[0])*(cc[2]-aa[2])-(bb[2]-aa[2])*(cc[0]-aa[0])
            actual=[]
            for tri in good:
                lifted=[[x,f32(aa[1]+dx*(x-aa[0])+dz*(z-aa[2])),z] for x,z in tri]
                u,v,k=lifted
                signed=(v[0]-u[0])*(k[2]-u[2])-(v[2]-u[2])*(k[0]-u[0])
                if signed*sx<0.:lifted.reverse()
                actual.append(lifted)
            one_face=dict(index=idx,actual_old_xyz=rawface,once_exact_xz_new_xyz=actual,
                          poses=[r for r in source["physical_witnesses"] if r["actual"]["face_index"]==idx],
                          footprint_gap_m2=gap.GetArea(),footprint_extra_m2=over.GetArea())

    emitted=union(triangles)
    intersections={}
    for idx,shape in impacted.items():
        for ring in chains(shape):
            for a,b in segments(ring):
                for c,d in [edge for rim in chains(cut) for edge in segments(rim)]:
                    p=precise_x(a,b,c,d)
                    if p is not None:intersections.setdefault(p,set()).add(tuple(sorted((a,b))))
    snapped=[]
    blocked=[]
    for p,edges in sorted(intersections.items()):
        found=nearest_shared(p,sorted(edges))
        if found is None:blocked.append(list(map(float,p)))
        else:snapped.append(dict(exact=list(map(float,p)),pin=list(map(float,found))))
    if emit_one is not None:
        if not one_face:raise ValueError("Requested native face did not pass exact projection; no fixture")
        emit_one.write_text(json.dumps(one_face,separators=(",",":"))+"\n")
    return dict(scope="AUTHORITATIVE_EMITTED_PHYSICAL_ATLAS_ONLY_OFFLINE",
                unchanged_original_indices=[idx for idx,_ in physical if idx not in impacted],
                original_intersected_faces=groups,crossing_count=len(intersections),
                nearby_exact_f32_pins=snapped,unrepresentable_unchanged_edges=blocked,
                required_macro_gap_after_f32_m2=desired.Difference(emitted).GetArea(),
                unintended_macro_after_f32_m2=emitted.Difference(desired).GetArea(),
                strict_projection=desired.SymDifference(emitted).IsEmpty() and
                desired.Boundary().Difference(emitted.Boundary()).IsEmpty() and
                emitted.Boundary().Difference(desired.Boundary()).IsEmpty())


def pinned_mouth(raw,proof):
    if hashlib.sha256(raw).hexdigest()!=proof["v3_payload_sha256"]:
        raise ValueError("Two-pin evidence is for a different authoritative V3 payload")
    model=json.loads(raw)
    old=tuple(proof["pin_old_outer_xyz"])
    new=tuple(proof["pin_new_outer_xyz"])
    far=tuple(proof["pin_new_far_xyz"])
    faces=[[tuple(f32(x) for x in p) for p in face] for face in model["candidate_faces"]]
    hit=[i for i,f in enumerate(faces) if old in f]
    assert hit==proof["exact_affected_outer_face_indices"]==[214,215]
    faces=[[new if p==old else p for p in f] for f in faces]
    j=proof["north_split_old_face_index"]
    assert j==1375
    a,b,c=faces[j]
    faces[j:j+1]=[[b,far,a],[far,c,a]]
    assert len(faces)==proof["after"]["faces"]==1402
    model["candidate_faces"]=faces
    return model

if __name__=="__main__":
    ap=argparse.ArgumentParser()
    ap.add_argument("capture",type=Path);ap.add_argument("mouth",type=Path)
    ap.add_argument("--two-pins",type=Path)
    ap.add_argument("--emit-face-19073",type=Path)
    q=ap.parse_args()
    raw=q.mouth.read_bytes()
    mouth=pinned_mouth(raw,json.loads(q.two_pins.read_text())) if q.two_pins else json.loads(raw)
    result=run(json.loads(q.capture.read_text()),mouth,q.emit_face_19073)
    print(json.dumps(result,indent=2))
    raise SystemExit(int(not result["strict_projection"]))
