import itertools,json,sys
from pathlib import Path
from w402_east_physical_conforming_screen import pinned_mouth,geos_triangulate,union,polygon,from_xyz,f32
from w402_east_actual_macro_audit import source_projection
s,m,p=map(Path,sys.argv[1:])
mouth=pinned_mouth(m.read_bytes(),json.loads(p.read_text()))
cut=union([from_xyz(f) for f in mouth["candidate_faces"]]).Difference(source_projection(("SouthTie","SouthKerb")))
src={f["native_face_index"]:from_xyz(f["xyz"]) for f in json.loads(s.read_text())["baseline_macro_native_faces"]}
out=[]
for n in (1,2,3):
 for group in itertools.combinations((19070,19071,19072),n):
    before=union([src[i] for i in group])
    keep=before.Difference(cut)
    tris=[[(f32(x),f32(z)) for x,z in t] for t in geos_triangulate(keep)]
    actual=union([t for t in tris if polygon(t).GetArea()>0])
    out.append(dict(source_faces=group, cut_area_m2=before.Intersection(cut).GetArea(), face_count=len(tris), exact_missing_m2=keep.Difference(actual).GetArea(),exact_extra_m2=actual.Difference(keep).GetArea(),both_boundaries_exact=all(q.IsEmpty() for q in (keep.Boundary().Difference(actual.Boundary()),actual.Boundary().Difference(keep.Boundary())))))
print(json.dumps(out,indent=2))
