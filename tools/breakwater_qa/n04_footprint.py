#!/usr/bin/python3
from osgeo import ogr
from math import hypot
from pathlib import Path
from collections import Counter
import json,sys
d=Path(sys.argv[1]); native=json.load(open(sys.argv[2]))
items={q['id']:q for q in json.load(open(d/'Breakwater_Docks_Masterplan_R7_1.json'))['items']}
r72=json.load(open(d/'R7_2_Traffic_and_Detail_Register.json'))
profile=next(q['stations_m_x_z_y'] for q in json.load(open(d/'Breakwater_Docks_R7_1_Terrain_and_Levels.json'))['road_profiles'] if q['id']=='N04')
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
expected={"N04Arm"+str(i)+k+"/Collision" for i in range(1,5) for k in ["Carriageway","LeftKerb","RightKerb","LeftFootway","RightFootway","LeftFeather","RightFeather","TieInCaps"]}
assert set(new_keys)==expected,new_keys
for k in A:
 if k!="MacroFormationCollision":assert B[k]==A[k],k
road,total=merged([t for k in new_keys for t in tris(B[k])])
spans=[(17.,26.),(35.,65.),(76.,110.),(139.,165.)]
bounds=line(path(spans[0][0]-1.25,spans[0][1]+1.25)).Buffer(6.45)
for l,h in spans[1:]:bounds=bounds.Union(line(path(l-1.25,h+1.25)).Buffer(6.45))
area_outside=surface_area(road.Difference(bounds))
overlap=total-road.GetArea()
assert area_outside<.001,area_outside
assert overlap<.0001,overlap
plan=json.load(open(d/"Breakwater_Docks_Masterplan_R7_1.json"))
land=poly(plan["land_polygon"])
off_land=surface_area(road.Difference(land))
assert off_land<1e-7,off_land
overlay=json.load(open(d/"R7_4_Integration_and_Stunt_Register.json"))
override={q["id"]:q for q in overlay["terrain_profile_overrides"]}
r73=json.load(open(d/"R7_3_Whole_Map_Corrections.json"))
edit={q["id"]:q for q in r73["point_and_path_edits"]}
def site_footprint(x):
 if x["id"] in override:
  q=override[x["id"]]
  if "width_m" in q:return line([(v[1],v[2]) for v in q["stations_m_x_z_y"]]).Buffer(q["width_m"]*.5)
 if "bounds" in x:
  p,q,u,v=x["bounds"]
  return poly([(p,q),(u,q),(u,v),(p,v)])
 if x.get("geometry"):return ogr.CreateGeometryFromJson(json.dumps(x["geometry"]))
 if "points" in x and len(x["points"])>1:return line(edit.get(x["id"],{}).get("points",x["points"])).Buffer(x.get("width",.25)*.5)
 return None
near=[]; overlays=[]
for oid,x in items.items():
 if oid=="N04" or x["layer"] in ("land_use","coverage","reference"):continue
 geom=site_footprint(x)
 if geom is None:continue
 gap=geom.Distance(road)
 hit=area(geom,road)
 if gap<8 or hit>.0001:near.append([oid,x["layer"],gap,hit])
 assert hit<1e-7,[oid,x["layer"],gap,hit]
for oid,r in override.items():
 if oid in items or "width_m" not in r:continue
 g=line([(v[1],v[2]) for v in r["stations_m_x_z_y"]]).Buffer(r["width_m"]*.5)
 hit=area(g,road)
 gap=g.Distance(road)
 if gap<8 or hit>.0001:overlays.append([oid,gap,hit])
 assert hit<1e-7,[oid,gap,hit]
cross=[]
for x in r72["physical_crossing_candidates"]:
 if x["road"]!="N04":continue
 for e in x["ends"]:
  near_cross=line(e).Buffer(.50)
  land_overlap=area(road,near_cross)
  gap=road.Distance(near_cross)
  assert land_overlap<1e-7,(x["id"],land_overlap,gap)
  cross.append((gap,x["id"]))
old=canon(A["MacroFormationCollision"]); new=canon(B["MacroFormationCollision"])
o,_=merged([t for t,n in (old-new).items() for dummy in range(n)])
n,_=merged([t for t,n in (new-old).items() for dummy in range(n)])
rem=area(road,n)
res=surface_area(o.SymmetricDifference(n.Union(road)))
assert rem<.004 and res<.02,(rem,res)
arms={}
for i in range(1,5):
 p,t=merged([t for k in new_keys if k.startswith("N04Arm"+str(i)) for t in tris(B[k])])
 arms[i]=p
arm_gap=[]
for i,g in arms.items():
 for j,k in arms.items():
  if i>=j:continue
  gap=g.Distance(k)
  assert area(g,k)<1e-8 and gap>0,(i,j,gap)
  arm_gap.append([gap,i,j])
hard_terminals={}
for k,v in native["audited_blocker_footprints"].items():
 g=poly(v)
 assert surface_area(g.Difference(land))<1e-7,k
 p03=site_footprint(items["P03"])
 assert area(g,p03)<1e-8,k
 ql={"land_edge_gap_m":g.Distance(land.Boundary()),"P03_gap_m":g.Distance(p03)}
 for oid in ("Y05","WST05"):
  where=site_footprint(items[oid])
  assert area(g,where)<1e-7,(k,oid)
  ql[oid+"_gap_m"]=g.Distance(where)
 # Includes the exact R7.4 6m VA-Y04 connector, not merely the Y04 rectangle.
 va=override["VA-Y04"]
 corridor=line([(v[1],v[2]) for v in va["stations_m_x_z_y"]]).Buffer(va["width_m"]*.5)
 assert area(g,corridor)<1e-7,k
 ql["VA_Y04_gap_m"]=g.Distance(corridor)
 hard_terminals[k]=ql
assert len(hard_terminals)==8,hard_terminals
def named_surface(prefix):
 eps=[]
 for k in A:
  if k.startswith(prefix):eps.extend(tris(A[k]))
 assert eps,prefix
 return merged(eps)[0]
junc={}
for q in r72["junctions"]:
 if q["id"] not in ("J05","J08"):continue
 p=ogr.Geometry(ogr.wkbPoint)
 p.AddPoint_2D(*q["point_xz"])
 junc[q["id"]]=road.Distance(p)
other={}
for name,owner in [("J05_CP21_N02","P75Road"),("J08_CP21_N03","N03Arm"),("existing_closed_workshop_approach","VA_Y04")]:
 old_zone=named_surface(owner)
 gap=road.Distance(old_zone)
 assert area(road,old_zone)<1e-7 and gap>0,(name,gap)
 other[name]=gap
report={"held_junction_point_gaps_m":junc,"old_native_nearby_surface_gaps_m":other,"new_area_m2":road.GetArea(),"new_floor_overlap_m2":overlap,"new_land_outside_polygon_m2":off_land,
 "land_edge_min_gap_m":road.Distance(land.Boundary()),"outside_survey_envelope_m2":area_outside,
 "nearest_held_crossing":sorted(set(cross)),"nearest_native_arms_plan_distances_m":sorted(arm_gap),
 "near_approved_footprints":sorted(near,key=lambda row:row[2]),"R74_exclusive_no_overlap_links":overlays,
 "exact_old_macro_triangles":sum((old&new).values()),"macro_boundary_overlap_m2":rem,"macro_local_partition_residual_m2":res,
 "physical_terminal_footprints":hard_terminals}
for oid in ("Y05","WST05"):
 target=site_footprint(items[oid])
 report[oid+"_plan_gap_m"]=target.Distance(road)
 assert area(target,road)<1e-7,oid
va=override["VA-Y04"]
r74=line([(v[1],v[2]) for v in va["stations_m_x_z_y"]]).Buffer(va["width_m"]*.5)
assert area(road,r74)<1e-7
report["VA_Y04_R74_reserved_connector_gap_m"]=road.Distance(r74)
waste=next(x for x in overlay["waste_collection_register"] if x["id"]=="WST05")
assert waste["bounds"]==items["WST05"]["bounds"] and "Retain reservation" in waste["placement_decision"]
report["WST05_R74_source_hold"]=waste["placement_decision"]
print(json.dumps(report,indent=2))
