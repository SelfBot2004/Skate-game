"""Both owners of the B03 shared notch, for a closed compact diagnostic only."""
import json
import sys

from n05_b03_apron_support_audit import f32, poly, union, xz
from n05_b03_single_face import cdt_wkb, lift


def orientation(a,b,c):
    return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])


def surface(source, kept):
    mesh=cdt_wkb(kept)
    out=[]
    for cell in mesh:
        ring=cell.GetGeometryRef(0)
        coordinates=[ring.GetPoint(i)[:2] for i in range(3)]
        if orientation(*coordinates)*orientation(*map(xz,source))<0:
            coordinates.reverse()
        out.append([lift(source,f32(x),f32(z)) for x,z in coordinates])
    return out


def footprint(tris):
    return union(poly(list(map(xz,t))) for t in tris)


def run(plan, old, audit):
    report=audit["witnesses"][1]
    a,b=report["segment"]
    vertex=report["candidate_notch"]["common_float32_vertex"]
    notch=poly([a,vertex,b])
    original_apron=[]
    for col in plan["rows"]:
        for row in col:
            a,b,c,d=([f32(v) for v in p] for p in (row[0][0],row[1][0],row[0][1],row[1][1]))
            original_apron.extend(t for t in ([a,b,c],[b,d,c]) if orientation(*map(xz,t))!=0)
    small_apron=[]
    changed_apron=[]
    touched=[]
    for i,t in enumerate(original_apron):
        g=poly(list(map(xz,t)))
        if g.Intersection(notch).GetArea()>1e-14:
            assert notch.Difference(g).GetArea() < 1e-14
            touched.append(i)
            changed_apron=surface(t,g.Difference(notch))
            small_apron.extend(changed_apron)
        else:
            small_apron.append(t)
    assert len(touched)==1
    full=footprint(original_apron)
    revised=footprint(small_apron)
    delta=revised.SymDifference(full.Difference(notch)).GetArea()
    assert delta==0
    changes=[]
    touched_shape=[]
    for row in old["changes"]:
        plane=row["vertices"]
        g=poly(list(map(xz,plane)))
        current=row["new_faces"]
        overlap=g.Intersection(notch).GetArea()
        if overlap>1e-14:
            touched_shape.append(row["face_index"])
            assert notch.Difference(g).GetArea() < 1e-14
            updated=surface(plane,g.Difference(revised))
        else:
            updated=current
        changes.append({"face_index":row["face_index"],"new_faces":updated})
    assert touched_shape==[4416]
    changed=next(x for x in changes if x["face_index"]==4416)
    source=next(x for x in old["changes"] if x["face_index"]==4416)
    original=poly(list(map(xz,source["vertices"])))
    terrain=footprint(changed["new_faces"])
    prior=footprint(source["new_faces"])
    def area(shape):
        return sum(item.GetArea() for item in shape if item.GetDimension()==2) if shape.GetGeometryName()=="GEOMETRYCOLLECTION" else (shape.GetArea() if shape.GetDimension()==2 else 0.)
    before=prior.Union(full)
    after=terrain.Union(revised)
    return dict(changes=changes, apron=changed_apron, report=dict(touched_shape=touched_shape,
                added_projected_gap_m2=area(original.Intersection(before.Difference(after))),
                added_double_owner_m2=area(terrain.Intersection(revised).Difference(prior.Intersection(full))),
                apron_source_triangle=touched[0],apron_footprint_delta_m2=delta,
                terrain_revised_overlap_m2=terrain.Intersection(revised).GetArea(),
                terrain_revised_hole_m2=original.Difference(terrain.Union(revised)).GetArea(),
                terrain_baseline_overlap_m2=prior.Intersection(full).GetArea(),
                terrain_baseline_hole_m2=original.Difference(prior.Union(full)).GetArea()))
if __name__=="__main__":
    print(json.dumps(run(*[json.load(open(a,encoding="utf-8")) for a in sys.argv[1:]]),separators=(",",":")))
