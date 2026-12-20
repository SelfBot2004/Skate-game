"""Exact J19 south two-face flip: XZ partition and derivative, no engine edits."""
import hashlib,json,math,struct
from pathlib import Path
from e05_pc18_k307_grade_coupon import gradient
from next_road_spans import line,polygon

P=Path("examples/breakwater_r74/j19_three_arm/j19-three-arm-surface.json")
raw=P.read_bytes()
d=json.loads(raw)
f32=lambda x:struct.unpack('f',struct.pack('f',x))[0]
p=d["portals"]["south"]
t=d["regions"]["Carriageway"]["vertices"]
idx=[2512,2515]
old=[[tuple(f32(x) for x in y) for y in t[3*i:3*i+3]] for i in idx]
a,b=[x for x in old[0] if x in old[1]]
c=next(x for x in old[0] if x not in old[1])
e=next(x for x in old[1] if x not in old[0])
new=[(c,e,a),(c,e,b)]
xz=lambda x:(x[0],x[2])
poly=lambda x:polygon(list(map(xz,x)))
oa,ob=map(poly,old)
na,nb=map(poly,new)
old_area=oa.Union(ob);new_area=na.Union(nb)
assert old_area.SymDifference(new_area).IsEmpty()
assert old_area.Boundary().Difference(new_area.Boundary()).IsEmpty()
assert new_area.Boundary().Difference(old_area.Boundary()).IsEmpty()
assert na.Intersection(nb).GetArea()==0.
assert set(sum((list(f) for f in old),[]))==set(sum((list(f) for f in new),[]))
def metrics(f):
    g=gradient(*f)
    return {"inward_grade_pct":100*sum(x*y for x,y in zip(g,p["inward_xz"])),
            "cross_grade_pct":100*sum(x*y for x,y in zip(g,p["right_xz"])),
            "resultant_grade_pct":100*math.hypot(*g),"projected_area_m2":poly(f).GetArea()}
x,z=line([xz(a),xz(b)]).Intersection(line([xz(c),xz(e)])).GetPoint_2D()
def h(u,v):
    l=math.dist(xz(u),(x,z))/math.dist(xz(u),xz(v))
    return u[1]+l*(v[1]-u[1])
print(json.dumps({"scope":"exact emitted input XZ proof, no original ground, kerb, held gate or road owner edit",
    "source_sha256":hashlib.sha256(raw).hexdigest(),"source_faces":idx,
    "old_metrics":[metrics(f) for f in old],"new_metrics":[metrics(f) for f in new],
    "literal_source_vertices_xyz":sorted(set(p for f in old for p in f)),
    "same_xz_area_and_boundary":True,"new_face_positive_overlap_m2":0,
    "shared_outline_area_m2":new_area.GetArea(),"changed_diagonal_max_height_mm":1000*abs(h(c,e)-h(a,b)),
    "credits_m":0},indent=2,sort_keys=True))
