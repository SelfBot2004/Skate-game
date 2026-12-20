import base64,hashlib,json,zlib
from pathlib import Path
from w402_lower_extension_screen import context,footprint_checks,polygon
from w402_east_actual_macro_audit import from_xyz,f32
a,v,_,guards,land=context()
ori=(-v[1],v[0])
guards.pop("W402LowerFootway")
indexed=[(k,p,p.GetEnvelope()) for k,p in guards.items()]
capture=json.loads(Path("docs/breakwater-docks/qa/w402-east-original-macro-capture.json").read_text())
raw=zlib.decompress(base64.b85decode(capture["payload"]))
assert hashlib.sha256(raw).hexdigest()==capture["sha256"] and len(raw)==capture["bytes"]
physical=json.loads(raw)["baseline_macro_native_faces"]
def loc(p):
 d=(p[0]-a[0],p[2]-a[1]);return [sum(x*y for x,y in zip(d,axis)) for axis in (v,ori)]
def to_xz(s,u):
 return [f32(x+s*i+u*j) for x,i,j in zip(a,v,ori)]
shapes={p["native_face_index"]:polygon(from_xyz(p["xyz"])) for p in physical}
old=json.loads(Path('docs/breakwater-docks/qa/west-footway-native-footprints.json').read_text())["walk"]["W402LowerFootway"]
from w402_lower_extension_screen import union
caps=union(old["caps"])
out=[]
for j in range(43,66):
 s=j/4
 # Test 3m longitudinal length; u -1.5 is edge of formation, not actual deck.
 g=polygon([to_xz(s,-4.5),to_xz(s+3,-4.5),to_xz(s+3,-1.5),to_xz(s,-1.5)])
 near=footprint_checks(g,indexed,5.)
 out.append(dict(start_m=s,end_m=s+3,intersections_m2={k:g.Intersection(p).GetArea() for k,p in shapes.items() if g.Intersects(p)},old_cap_m2=g.Intersection(caps).GetArea(),old_cap_clear_m=g.Distance(caps),nearest=near[:3],on_land=bool(land.Contains(g))))
stem=polygon([to_xz(7.75,-7.5),to_xz(17.25,-7.5),to_xz(17.25,-4.5),to_xz(7.75,-4.5)])
stem_guard=footprint_checks(stem,indexed,5.)
print(json.dumps(dict(scope="RELOCATED_PLAN_ONLY", stem={"bounds_s_u":[[7.75,17.25],[-7.5,-4.5]],"nearest":stem_guard[:3],"old_cap_distance_m":stem.Distance(caps),"old_cap_overlap_m2":caps.Intersection(stem).GetArea(),"on_land":bool(land.Contains(stem))}, exact_physical_positions={p["native_face_index"]:[loc(q) for q in p["xyz"]] for p in physical},rooms=out),indent=2))
