"""Review-only: separate the broad untouched source wedge before triangulation."""
import json
import sys

from n05_b03_apron_support_audit import xz, union, poly
from n05_b03_single_face import lift, cdt_wkb

plan, source, cut = [json.load(open(path)) for path in sys.argv[1:]]
support = []
for column in plan["rows"]:
    for row in column:
        a,b,c,d=map(xz,(row[0][0],row[1][0],row[0][1],row[1][1]))
        support.extend(g for t in ([a,b,c],[b,d,c]) if (g:=poly(t)).GetArea())
support=union(support)
for rec in cut["changes"]:
    if rec["face_index"] not in (4411,4418):
        continue
    original=rec["vertices"]
    face=poly([xz(v) for v in original])
    stop=face.Intersection(support).GetEnvelope()[2]-.005
    north=poly([(-210,-45),(-180,-45),(-180,stop),(-210,stop)])
    wedge=face.Intersection(north)
    assert wedge.Intersection(support).GetArea()==0
    retained=face.Difference(support)
    tail=retained.Difference(north)
    facets=[]
    def winding(t):
        a,b,c=t
        return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    for part in (wedge,tail):
        g=cdt_wkb(part)
        for i in range(g.GetGeometryCount()):
            ring=g.GetGeometryRef(i).GetGeometryRef(0)
            coords=[ring.GetPoint(j)[:2] for j in range(3)]
            if winding(coords)*winding([xz(v) for v in original])<0:
                coords.reverse()
            facets.append([lift(original,*p) for p in coords])
    emitted=union(poly([xz(v) for v in tri]) for tri in facets)
    print(json.dumps({"face":rec["face_index"],"wedge_limit_z":stop,"source_wedge_m2":wedge.GetArea(),
                      "whole_source_excluded_m2":face.Intersection(support).GetArea(),
                      "rounded_overlap_m2":emitted.Intersection(support).GetArea(),
                      "rounded_boundary_delta_m2":emitted.SymDifference(retained).GetArea(),
                      "facets":len(facets)}),file=sys.stderr)
    rec["new_faces"]=facets
print(json.dumps(cut,separators=(",",":")))
