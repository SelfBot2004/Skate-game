"""Verify the compact J08 combined witness artifact, not full terrain coverage."""
import hashlib
import json
import sys
from fractions import Fraction
from pathlib import Path
from j08_macro_source_cut import area, f32, flatten, ogr, poly

q=Path("docs/breakwater-docks/qa")
p=Path(sys.argv[1])
get=lambda path:json.loads(path.read_text())
req=get(q/"j08-native-macro-request.json")
src=get(q/"j08-native-macro-source.json")
old=get(q/"j08-native-dyadic-bisection-selection.json")
selected=get(p/"j08-native-exact-lattice-selection.json")
native=get(p/"j08-native-exact-lattice-combined.json")
singles=get(p/"j08-native-exact-lattice-singles.json")
fixed=[v for i,v in enumerate(old["faces"]) if i not in (3,4)]
assert selected["faces"][:-1]==fixed and len(selected["faces"])==8
assert len(singles)==384
for i in (76,77):
    assert sum(i in r["exact"] for r in singles.values())==selected["single_exact_counts"][str(i)]
m=ogr.Geometry(ogr.wkbMultiPolygon)
for v in req["downstream_cut_quads"]:m.AddGeometry(poly(v))
cut=m.UnionCascaded()
g=[poly(flatten(t)) for t in selected["faces"]]
pair=sum(area(a.Intersection(b)) for i,a in enumerate(g) for b in g[i+1:])
over=sum(area(a.Intersection(cut)) for a in g)
assert pair==over==0 and all(a.IsValid() and area(a) for a in g)
f=next(r["world"] for r in src["faces"] if r["source_triangle"]==33082)
x0,y0,z0=map(Fraction,f[0])
assert not area(g[-1].Difference(poly(flatten(f))))
for vx,vy,vz in selected["faces"][-1]:
    x,y,z=map(Fraction,(vx,vy,vz))
    assert y==y0+Fraction(174483,2**26)*(z-z0-(x-x0))
    assert (vx,vy,vz)==(f32(vx),f32(vy),f32(vz))
keys=[w["index"] for w in req["witnesses"]]
assert native["hit"]==native["exact"]==keys
print(json.dumps({"native_hits":len(keys),"native_exact":len(keys),"source_face":33082,
  "combined_triangles":len(g),"f32_on_plane_replacement":True,"pairwise_overlap_m2":pair,
  "cutter_overlap_m2":over,"scope":"coupon only; not complete terrain or road clearance",
  "single_digest_sha256":hashlib.sha256((p/"j08-native-exact-lattice-singles.json").read_bytes()).hexdigest()},indent=2))
