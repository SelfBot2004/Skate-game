from pathlib import Path
import json, math, sys
sys.path.insert(0,"tools/breakwater_qa")
from road_followup_audit import reserve_geometry
from j17_preflight import polygon
from next_road_spans import point
d=Path("docs/breakwater-docks/qa")
p=json.loads((d/"n05-b03-shared-grade-plan.json").read_text())["pedestrian_spur_datum"]
common,_,_=reserve_geometry()
r=common["ACC-B03"].Union(common["W6-B03"])
g=p["retained_gate_xz_m"]; b=p["retained_reserve_boundary_xz_m"]; c=p["apron_edge_xz_m"]; h=p["retained_gate_y_m"]
L=math.dist(g,c); axis=[(c[i]-g[i])/L for i in range(2)]; across=[-axis[1],axis[0]]
def at(s,u):
 return [g[i]+axis[i]*s+across[i]*u for i in range(2)]
def boundary(u):
 s0,s1=0.,L
 if not r.Intersects(point(at(s0,u))) or r.Intersects(point(at(s1,u))): raise ValueError(u)
 for _ in range(50):
  m=(s0+s1)/2
  if r.Intersects(point(at(m,u))): s0=m
  else: s1=m
 return s1
# Use one mouthward-constant grade datum. Entire 2 m-wide strip starts
# 2 mm past the most protruding edge of the protected union.
us=[i/500 for i in range(-499,500)]
boundaries=[boundary(u) for u in us]
a=max(boundaries)+0.002
run=L-a
assert run>0.35
design_h=h+0.05*run/1.5-0.001
shape=polygon([at(a,-.998),at(L,-.998),at(L,.998),at(a,.998)])
assert shape.IsValid()
assert shape.Intersection(r).GetArea()<1e-10
old_path=Path("examples/breakwater_r74/n05_stores_join/protected_witnesses.json")
old=json.loads(old_path.read_text())
controls=sorted({tuple(pt) for key in ("ACC-B03","W6-B03") for pt in old[key]})
assert all(not shape.Intersects(point(pt)) for pt in controls)
for dx in [-.05,0,.05]:
 for dz in [-.05,0,.05]:
  controls.append((-182+dx,-38+dz))
def at3(t,u):
 q=at(a+run*t,u)
 y=h+(design_h-h)*(3*t*t-2*t*t*t)
 return [q[0],y,q[1]]
rows=[[at3(i/40,u) for u in [-.998,-.5,0.,.5,.998]] for i in range(41)]
print(json.dumps({"sections":rows,"controls":controls,"target_y":design_h,"run_m":run,"crossfall":0,"assay_width_m":1.996,"overlap_m2":shape.Intersection(r).GetArea(),
"minimum_reserve_clearance_mm":1000*shape.Distance(r),
"maximum_cubic_grade_percent":150*(design_h-h)/run,"centerline_target_y":p["derived_max_apron_y_m"],"vs_asphalt_above_mm":1000*(design_h-p["road_asphalt_edge_y_m"]),
"trailing_edge_gaps_m":[a-min(boundaries),a-max(boundaries)]},separators=(",",":")))
