"""Offline exact V3 exterior deviation; no retained macro or mounted result."""
import base64,hashlib,json,math,sys,zlib
from pathlib import Path
from w402_east_actual_macro_audit import from_xz
from w402_lower_extension_screen import context,union,polygon
from w402_east_macro_shared_pin_screen import f32
from next_road_spans import point
Q=Path("docs/breakwater-docks/qa")
def read(f): return json.loads((Q/f).read_text())
d=read("w402-east-original-macro-capture.json");raw=zlib.decompress(base64.b85decode(d["payload"]))
assert hashlib.sha256(raw).hexdigest()==d["sha256"]
capture=json.loads(raw)
raw_v3=Path(sys.argv[1]).read_bytes()
if hashlib.sha256(raw_v3).hexdigest()!="d2cace22c9e676c42b75ec9ab4a0b898708cc28afcaf2da607b588815c97d730":
    raise ValueError("expected exact V3 native mouth payload")
original_payload=json.loads(raw_v3)
original=union([from_xz(x) for x in original_payload['exact_macro_cut_triangles_xz']])
ring=[tuple(p[:2]) for p in original.GetGeometryRef(0).GetPoints()[:-1]]
pins=[p for p in read("w402-east-macro-shared-pin-screen.json")["new_exact_pins"]
      if all(sum(q)==-230. for q in p["source_edges_xz"][0])]
assert len(pins)==2
changes={}
out=[]
for row in pins:
    raw=tuple(row["intersection_xz"])
    pin=tuple(row["snapped_xz"])
    assert all(f32(x)==x for x in pin) and sum(pin)==-230.
    def proj(i):
        a,b=ring[i],ring[(i+1)%len(ring)]
        d=tuple(y-x for x,y in zip(a,b))
        t=sum((x-y)*z for x,y,z in zip(raw,a,d))/sum(z*z for z in d)
        closest=tuple(x+t*y for x,y in zip(a,d))
        return math.dist(raw,closest) if 0<t<1 else math.inf,t
    i=min(range(len(ring)),key=lambda j:proj(j)[0])
    dist,t=proj(i)
    assert dist<1.e-8
    changes.setdefault(i,[]).append((t,pin))
    d=math.dist(raw,pin)
    out.append({"old_exact_rim_crossing":raw,"shared_exact_pin":pin,
                "pin_move_m":d,"adjacent_existing_rim_xyz2":[ring[i],ring[(i+1)%len(ring)]]})
new=[]
for i,p in enumerate(ring):
    new.append(p)
    new.extend(q for _,q in sorted(changes.get(i,[])))
new_shape=polygon(new)
assert new_shape.IsValid()
added=new_shape.Difference(original); retained=original.Difference(new_shape)
_,_,_,guards,land=context()
native=read("w402-east-original-source.json")
hard=union([[(v["xyz"][0],v["xyz"][2]) for v in r["v"]] for r in native["triangles"]["Pavement"]])
repair=union([[(v["xyz"][0],v["xyz"][2]) for v in r["v"]] for k in ("SouthTie","SouthKerb") for r in native["triangles"][k]])
original_caps=read("west-footway-native-footprints.json")["walk"]["W402LowerFootway"]["caps"]
guards.pop("W402LowerFootway")
assert all(not added.Intersects(g) for g in guards.values())
assert all(not added.Intersects(polygon(g)) for g in original_caps)
assert new_shape.Intersection(hard).GetArea()==0.
assert added.Intersection(repair).GetArea()==0. and retained.Intersection(repair).GetArea()==0.
assert land.Contains(new_shape)
witnesses=[point(r["actual"]["position"][0:3:2]) for r in capture["physical_witnesses"] if r["actual"]]
assert all(not added.Intersects(p) and not retained.Intersects(p) for p in witnesses)
assert len(witnesses)==156
print(json.dumps({"scope":"two minimal source-diagonal pin deviations only; no grade revalidation, fan emission, collision mutation, guarded route or credit",
    "tested_registered_guards":len(guards),"exact_old_panels_checked":len(original_caps),"untouched_actual_native_witnesses":len(witnesses),
    "actual_hard_overlap":new_shape.Intersection(hard).GetArea(),
    "old_repair_outline_changed_area_m2":added.Intersection(repair).GetArea()+retained.Intersection(repair).GetArea(),
    "new_added_macro_take_m2":added.GetArea(),"old_macro_restored_m2":retained.GetArea(),
    "new_min_clearance_to_original_caps_m":min(new_shape.Distance(polygon(g)) for g in original_caps),
    "min_deviation_clearance_to_actual_prior_ray_m":min(min(added.Distance(p),retained.Distance(p)) for p in witnesses),
    "pins":out,"new_cutter_rim_xz":new},indent=2))
