#!/usr/bin/python3
from osgeo import ogr
from math import hypot
from pathlib import Path
from collections import Counter
import json,sys
d=Path(sys.argv[1]); native=json.load(open(sys.argv[2]))
items={q['id']:q for q in json.load(open(d/'Breakwater_Docks_Masterplan_R7_1.json'))['items']}
r72=json.load(open(d/'R7_2_Traffic_and_Detail_Register.json'))
profile=next(q['stations_m_x_z_y'] for q in json.load(open(d/'Breakwater_Docks_R7_1_Terrain_and_Levels.json'))['road_profiles'] if q['id']=='E02')
def poly(points):
 g=ogr.Geometry(ogr.wkbLinearRing)
 for x,z in points:g.AddPoint_2D(x,z)
 if points[0]!=points[-1]:g.AddPoint_2D(*points[0])
 p=ogr.Geometry(ogr.wkbPolygon);p.AddGeometry(g)
 return p
def line(points):
 p=ogr.Geometry(ogr.wkbLineString)
 for q in points:p.AddPoint_2D(*q)
 return p
def pt(q):
 p=ogr.Geometry(ogr.wkbPoint); p.AddPoint_2D(*q); return p
def surface_area(g):
 if g is None or g.IsEmpty():return 0.
 if g.GetGeometryName() in ("POLYGON","MULTIPOLYGON"):return g.GetArea()
 return sum(surface_area(g.GetGeometryRef(i)) for i in range(g.GetGeometryCount()))
def area(a,b):return surface_area(a.Intersection(b))
def tris(flat):
 for i in range(0,len(flat),3):yield flat[i:i+3]
def merged(t):
 group=ogr.Geometry(ogr.wkbMultiPolygon)
 total=0
 for tri in t:
  p=poly([(x,z) for x,y,z in tri])
  a=p.GetArea()
  if a<1e-10:continue
  total+=a;group.AddGeometry(p)
 g=group.UnionCascaded()
 assert g and not g.IsEmpty()
 return g,total
def xz(s):
 for q,a in zip(profile,profile[1:]):
  if q[0]<=s<=a[0]:
   t=(s-q[0])/(a[0]-q[0])
   return (q[1]+(a[1]-q[1])*t,q[2]+(a[2]-q[2])*t)
 raise ValueError(s)
def path(l,h):
 return [xz(l)]+[(x,z) for s,x,z,y in profile if l<s<h]+[xz(h)]
def canon(f):
 return Counter(tuple(sorted(tuple(p) for p in tri)) for tri in tris(f))

A,B=native['base'],native['candidate']
new_keys=sorted(set(B)-set(A))
expected={"E02"+f+k+"/Collision" for f in ['South','North'] for k in ["Carriageway","LeftKerb","RightKerb","LeftFootway","RightFootway","LeftFeather","RightFeather","TieInCaps"]}
assert set(new_keys)==expected,new_keys
for k in A:
 if k!="MacroFormationCollision":assert B[k]==A[k],k
road,total=merged([t for k in new_keys for t in tris(B[k])])
bounds=line(path(50.75,80.25)).Buffer(6.60).Union(line(path(94.75,146.25)).Buffer(6.60))
outside=surface_area(road.Difference(bounds))
overlap=total-road.GetArea()
assert outside<.001,(outside,road.GetEnvelope())
assert overlap<.0001,overlap
def site_footprint(x):
 if "bounds" in x:
  p,q,u,v=x["bounds"]
  return poly([(p,q),(u,q),(u,v),(p,v)])
 if x.get("geometry"):return ogr.CreateGeometryFromJson(json.dumps(x["geometry"]))
 if "points" in x and len(x["points"])>1:return line(x["points"]).Buffer(x.get("width",.25)*.5)
 return None
def related(obj):
 return obj['id']=='E02' or obj['layer'] in ("land_use","coverage", "reference")
near=[]
checked=0
for id,x in items.items():
 if related(x):continue
 g=site_footprint(x)
 if g is None or g.IsEmpty():continue
 checked+=1
 distance=road.Distance(g)
 intersect=area(road,g)
 if distance<10 or intersect>0:near.append([id,x["layer"],distance,intersect])
 assert intersect<1e-7,(id,x["layer"],distance,intersect)
assert any(x[0]=="WST15" for x in near),near
base_n02,_=merged([t for k in A if k.startswith('N02East') for t in tris(A[k])])
pcp=[]
for x in r72["physical_crossing_candidates"]:
 if x["road"]!="E02":continue
 section=area(road,line(x["ends"][0]).Buffer(.50))
 d=road.Distance(line(x["ends"][0]).Buffer(.50))
 assert section<1e-7,(x["id"],section,d)
 pcp.append((d,x["id"]))
junctions=[(road.Distance(pt(q["point_xz"])),q["id"]) for q in r72["junctions"] if "E02" in q["roads"]]
old=canon(A["MacroFormationCollision"]); new=canon(B["MacroFormationCollision"])
r,_=merged([t for t,n in (old-new).items() for dummy in range(n)])
a,_=merged([t for t,n in (new-old).items() for dummy in range(n)])
macro_overlap=area(road,a)
partition=surface_area(r.SymmetricDifference(a.Union(road)))
assert macro_overlap<.003,macro_overlap
assert partition<.009,partition
assert area(road,base_n02)<1e-7 and road.Distance(base_n02)>5
report={"native_footprint_m2":road.GetArea(),"new_floor_region_overlap_m2":overlap,"rho_max_screen_6p6m_outside_m2":outside,
 "checked_planning_objects":checked,"closest_within_10m":near,"nearby_crossings":sorted(pcp)[:3],"nearby_junctions":sorted(junctions)[:3],
 "gap_to_CP19_N02_east_road_m":road.Distance(base_n02),"exact_retained_macro_triangles":sum((old&new).values()),
 "native_remaining_macro_boundary_overlap_m2":macro_overlap,"macro_repartition_projected_residual_m2":partition}
terminal={}
for name,p in native.get('audited_blocker_footprints',{}).items():
 g=poly(p)
 for id in ["WST15","E03","E05","ACC-B22","B24","ENV-RT15","ENV-RT24"]:
  x=site_footprint(items[id])
  assert area(g,x)<1e-7,(name,id,area(g,x))
 terminal[name]={"plan_area_m2":g.GetArea(),"WST15_gap_m":g.Distance(site_footprint(items["WST15"]))}
assert len(terminal)==4,terminal
report["native_terminal_footprint"]=terminal
gaps={}
for tag,l,h in [("J17",33.063,49.063),("J18",153.68,169.68),("WST15_gap",81.,94.)]:
    centerline=line(path(l,h))
    gaps[tag]=road.Distance(centerline)
    assert area(road,centerline.Buffer(.50))<1e-7,(tag,gaps[tag])
report["survey_control_chainage_clearance_m"]=gaps
parts={}
for k in ("South","North"):
    parts[k]=merged([t for q in new_keys if q.startswith("E02"+k) for t in tris(B[q])])[0]
report["two_new_road_blocks_plan_gap_m"]=parts["South"].Distance(parts["North"])
report["two_cap_chainage_gap_m"]=94.75-80.25
report["two_new_road_blocks_plan_overlap_m2"]=area(parts["South"],parts["North"])
# Bound the Euclidean near-edge separation using the independently surveyed
# centers at the two ends and both radial extent limits (6.60m each). The
# intervening 14.50m is a chainage gap, not corner-to-corner plan distance.
a0,b0=xz(80.25),xz(94.75)
min_euclidean_bound=hypot(a0[0]-b0[0], a0[1]-b0[1])-2*6.60
assert report["two_new_road_blocks_plan_overlap_m2"]<1e-8 and report["two_new_road_blocks_plan_gap_m"]>max(0,min_euclidean_bound)
rb=json.load(open(Path(sys.argv[1])/"R7_4_Integration_and_Stunt_Register.json"))
witness=next(row for row in rb["waste_collection_register"] if row["id"]=="WST15")
assert witness["bounds"]==items["WST15"]["bounds"] and "hold" in witness["placement_decision"]
assert road.Distance(site_footprint(items["WST15"]))>0
report["WST15_R74_reservation_unchanged"]=witness["placement_decision"]
report["closest_false_layout_risk"]={q:next(x[2] for x in near if x[0]==q) for q in ("E03","E05","WST15","ENV-RT15")}
print(json.dumps(report,indent=2))
