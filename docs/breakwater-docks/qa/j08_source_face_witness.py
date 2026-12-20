"""Offline exact-XZ witness classification for J08 mounted rejection."""
import json
from math import dist, sqrt
import sys
from n05_b03_single_face import cdt, lift, poly, ogr


def area(g):
    if g.GetGeometryName() in ("POLYGON","MULTIPOLYGON"):
        return g.GetArea()
    if g.GetGeometryName() == "GEOMETRYCOLLECTION":
        return sum(area(part) for part in g)
    return 0.

def clip_faces(faces, cutter):
    """Difference once per original face; unchanged faces stay byte-exact."""
    changed=[]
    retained=[]
    for face in faces:
        footprint=poly([(x,z) for x,_,z in face])
        if area(footprint.Intersection(cutter)) == 0:
            retained.append(face)
            continue
        residue=footprint.Difference(cutter)
        pieces=[]
        if not residue.IsEmpty():
            for tri in cdt(residue):
                points=tri.GetGeometryRef(0).GetPoints()[:-1]
                new_tri=[lift(face,x,z) for x,z in points]
                # Drop no geometry; keep the original XZ winding.
                def winding(v):
                    (x,_,z),(a,_,b),(c,_,d)=v
                    return (a-x)*(d-z)-(b-z)*(c-x)
                if winding(new_tri)*winding(face)<0:
                    new_tri.reverse()
                pieces.append(new_tri)
        changed.append(dict(source=face, triangles=pieces, removed_m2=footprint.GetArea()-area(residue)))
    return {"unchanged_faces":retained,"clipped_faces":changed}

def up_normal(tri):
    a,b,c=tri
    u=[c[i]-a[i] for i in range(3)]
    v=[b[i]-a[i] for i in range(3)]
    n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
    norm=sqrt(sum(k*k for k in n))
    return [k/norm for k in n] if norm else None

def projected_boundary(face):
    p=poly([(x,z) for x,_,z in face])
    return p.Boundary()

def run(evidence):
    cuts = ogr.Geometry(ogr.wkbMultiPolygon)
    start = evidence["splice"]["retained_cut_quads"]
    for quad in evidence["native_cut_vertices_xz"][start:]:
        cuts.AddGeometry(poly([tuple(v) for v in quad]))
    cutter = cuts.UnionCascaded()
    assert cutter is not None and cutter.IsValid()
    out = []
    for old,new in zip(evidence["original_witness"], evidence["candidate_witness"],strict=True):
        assert (old["station"],old["u"],old["du"],old["point"][::2]) == (new["station"],new["u"],new["du"],new["point"][::2])
        x,_,z=old["point"]
        witness=ogr.Geometry(ogr.wkbPoint)
        witness.AddPoint_2D(x,z)
        a=[f for f in old["faces"] if poly([(x,z) for x,_,z in f]).Intersects(witness)]
        b=[f for f in new["faces"] if poly([(x,z) for x,_,z in f]).Intersects(witness)]
        out.append(dict(station=old["station"],u=old["u"],du=old["du"],
                        same_height=old["hit"]==new["hit"],same_normal=old["normal"]==new["normal"],
                        local_face_arrays_exact=old["faces"]==new["faces"],old_support_faces=len(a),new_support_faces=len(b),
                        exact_shared_support_faces=sum(f in b for f in a),cut_distance_m=cutter.Distance(witness),
                        old_faces_cut_m2=[area(poly([(x,z) for x,_,z in f]).Intersection(cutter)) for f in a],
                        local_old_facet_matches=[dict(facet_index=i,old_normal_delta=dist(n, old["normal"]),
                             candidate_normal_delta=dist(n,new["normal"]),xz_edge_distance_m=projected_boundary(f).Distance(witness))
                             for i,f in enumerate(old["faces"]) if (n:=up_normal(f)) is not None]))
    faces = {tuple(tuple(v) for v in f): f for row in evidence["original_witness"] if row["u"] != 0. for f in row["faces"]}
    return {"cutter_m2":cutter.GetArea(),"witnesses":out,"local_macro_reduction":clip_faces(faces.values(),cutter)}

if __name__=="__main__":
    print(json.dumps(run(json.load(open(sys.argv[1]))),indent=2))
