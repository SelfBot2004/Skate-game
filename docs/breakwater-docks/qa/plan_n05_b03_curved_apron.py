"""Generate a closed N05/B03 curved apron trial outside the exact survey."""
from pathlib import Path
from osgeo import ogr
import json, math, sys
sys.path.insert(0,"tools/breakwater_qa")
from road_followup_audit import reserve_geometry
from j17_preflight import polygon
from next_road_spans import point

p=json.loads(Path("docs/breakwater-docks/qa/n05-b03-shared-grade-plan.json").read_text())["pedestrian_spur_datum"]
common,_,_=reserve_geometry()
r=common["ACC-B03"].Union(common["W6-B03"])
g=p["retained_gate_xz_m"]; c=p["apron_edge_xz_m"]; h=p["retained_gate_y_m"]
L=math.dist(g,c); axis=[(c[i]-g[i])/L for i in range(2)]; across=[-axis[1],axis[0]]

def at(s,u):
 return [g[i]+axis[i]*s+across[i]*u for i in range(2)]

def boundary(u):
 line=ogr.Geometry(ogr.wkbLineString)
 for s in (0.,L):
  line.AddPoint_2D(*at(s,u))
 seam=r.Intersection(line)
 if seam.IsEmpty() or r.Intersects(point(at(L,u))):
  raise ValueError(f"protected boundary not bracketed at offset {u:.6f}")
 def points_of(geom):
  if geom.GetPointCount():
   yield from geom.GetPoints()
  else:
   for part in geom:
    yield from points_of(part)
 return max((x-g[0])*axis[0]+(z-g[1])*axis[1] for x,z,*_ in points_of(seam))

# Split wherever the exact polygon boundary turns, not fixed step
# splines that can chord across an unseen surveyed reserve vertex.
u_ticks=[-.998,.998]
for part in (list(r) if r.GetGeometryName()=="MULTIPOLYGON" else [r]):
 for ring in part:
  for x,z,*_ in ring.GetPoints():
   u=(x-g[0])*across[0]+(z-g[1])*across[1]
   if -.998<u<.998:
    u_ticks.append(u)
u_ticks=sorted(set(u_ticks))
u_ticks=[v for k,v in enumerate(u_ticks) if k==0 or v-u_ticks[k-1]>.00005]
assert u_ticks[0]==-.998 and u_ticks[-1]==.998
base=[boundary(u) for u in u_ticks]
starts=[s+.004 for s in base]
cap=max(starts); run=L-cap
design_h=h+.05*run/1.5-.001
def at3(s,u):
 q=at(s,u)
 t=max(0.,min(1.,(s-cap)/run))
 return [q[0],h+(design_h-h)*(3*t*t-2*t*t*t),q[1]]

def union(items):
 out=items[0]
 for q in items[1:]:out=out.Union(q)
 return out

parts=[polygon([at(starts[i],u_ticks[i]),at(L,u_ticks[i]),at(L,u_ticks[i+1]),at(starts[i+1],u_ticks[i+1])]) for i in range(len(u_ticks)-1)]
shape=union(parts)
assert shape.IsValid() and all(q.IsValid() for q in parts)
assert not r.Intersects(shape), (shape.Intersection(r).GetArea(),shape.Distance(r))
assert min(q.GetArea() for q in parts)>.00005
control_file=Path("examples/breakwater_r74/n05_stores_join/protected_witnesses.json")
reg=json.loads(control_file.read_text())
protected=sorted({tuple(pt) for name in ("ACC-B03","W6-B03") for pt in reg[name]})
assert all(not shape.Intersects(point(pt)) for pt in protected)
rim=[at(boundary(u)-.003,u) for u in u_ticks]+[at(boundary(u)-.003,u) for u in [(a+b)/2 for a,b in zip(u_ticks,u_ticks[1:])]]
extra=[(-182+dx,-38+dz) for dx in [-.05,0,.05] for dz in [-.05,0,.05]]
slabs=[]
rows=[]
for i in range(len(starts)-1):
 left,right=u_ticks[i:i+2]
 a,b=starts[i:i+2]
 slabs.append([at3(a,left),at3(L,left),at3(L,right),at3(b,right)])
 rows.append([[[at3(a,left),at3(b,right)],[at3(cap,left),at3(cap,right)]]]+
   [[[at3(cap+run*j/32,left),at3(cap+run*j/32,right)],
     [at3(cap+run*(j+1)/32,left),at3(cap+run*(j+1)/32,right)]] for j in range(32)])
gaps=[]
for i in range(len(u_ticks)-1):
 for j in range(33):
  t=j/32
  u=u_ticks[i]+(u_ticks[i+1]-u_ticks[i])*t
  gap=(1-t)*starts[i]+t*starts[i+1]-boundary(u)
  gaps.append(gap)
assert min(gaps)>.0035 and max(gaps)<.0045, (min(gaps),max(gaps))
print(json.dumps({"slabs":slabs,"rows":rows,"controls":protected+extra+rim,
  "plan":{"width_m":u_ticks[-1]-u_ticks[0],"contour_sections":len(slabs),"cut_area_m2":shape.GetArea(),
  "shortest_m":L-max(starts),"longest_m":L-min(starts),"overlap_area_m2":shape.Intersection(r).GetArea(),
  "minimum_outline_clearance_mm":shape.Distance(r)*1000,
  "edge_along_axis_gap_mm":[min(gaps)*1000,max(gaps)*1000],"sampled_setback_points":len(gaps),
  "entry_y_m":h,"apron_y_m":design_h,"rise_grade_percent":150*(design_h-h)/run,
  "apron_relative_asphalt_step_mm":1000*(design_h-p["road_asphalt_edge_y_m"]),
  "unchanged_control_count":len(protected)+len(extra)+len(rim),"inner_rim_controls":len(rim),
  "predecessor_rectangle_gap_mm_min_max":[2.,951.4166]}}))
