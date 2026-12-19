#!/usr/bin/python3
from osgeo import ogr
from math import hypot
from pathlib import Path
from collections import Counter
import json,sys
d=Path(sys.argv[1]); native=json.load(open(sys.argv[2]))
items={q['id']:q for q in json.load(open(d/'Breakwater_Docks_Masterplan_R7_1.json'))['items']}
r72=json.load(open(d/'R7_2_Traffic_and_Detail_Register.json'))
profile=next(q['stations_m_x_z_y'] for q in json.load(open(d/'Breakwater_Docks_R7_1_Terrain_and_Levels.json'))['road_profiles'] if q['id']=='N02')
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
keys=[k for k in B if k.startswith('P75')]
expected={'P75CourtPavement/Collision','P75RearWalk/Collision'}
expected|={'P75Road'+word+seg+'/Collision' for word in ['West','East'] for seg in ['Carriageway','LeftKerb','RightKerb','LeftFootway','RightFootway','LeftFeather','RightFeather','TieInCaps']}
assert set(keys)==expected,keys
court=poly(items['P75']['geometry']['coordinates'][0])
rear=poly(items['P75-REAR']['geometry']['coordinates'][0])
drive=line(items['P75-D']['points']).Buffer(items['P75-D']['width']/2)
walk=line(items['P75-W']['points']).Buffer(items['P75-W']['width']/2)
junction=pt(next(j['point_xz'] for j in r72['junctions'] if j['id']=='J05'))
PC19=line(next(x['ends'][0] for x in r72['physical_crossing_candidates'] if x['id']=='PC19')).Buffer(.5)
G={k:merged(tris(B[k])) for k in keys}
# The R7 court polygons are authored doubles; Godot float coordinates can perturb their edge sub-mm.
C,ct=G['P75CourtPavement/Collision']; F,ft=G['P75RearWalk/Collision']
cg=C.Union(F)
assert abs(F.GetArea()-30.4)<.002 and cg.SymmetricDifference(court).GetArea()<.002,(F.GetArea(),cg.SymmetricDifference(court).GetArea())
assert F.SymmetricDifference(rear).GetArea()<.002,(F.GetArea(),F.SymmetricDifference(rear).GetArea())
assert area(C,F)<.0001,(C.GetArea(),F.GetArea(),area(C,F))
report={'P75_pavement_m2':C.GetArea(),'rear_footway_m2':F.GetArea(),'court_total_m2':cg.GetArea(),'court_reserve_xz_delta_m2':cg.SymmetricDifference(court).GetArea(),'curb_and_rear_plan_overlap_m2':area(C,F),'road_section':{}}
both=[]
for branch,l,u in [('West',218.75,240.25),('East',261.75,281.25)]:
 names=[k for k in keys if k.startswith('P75Road'+branch)]
 road,total=merged([t for k in names for t in tris(B[k])])
 region=line(path(l,u)).Buffer(6.6)
 within=road.Difference(region).GetArea()
 disjoint=total-road.GetArea()
 held_gap=path(241.699,257.699)
 held_profile=line(held_gap).Buffer(6.26)
 # Measure the omitted interval without artificially permitting the new ends into the held core.
 protected=road.Distance(junction)
 report['road_section'][branch]={'built_m2':road.GetArea(),'intra_or_inter_floor_overlap_m2':disjoint,
  'outside_R71_6p6m_envelope_m2':within,'court_gap_m':road.Distance(cg),'J05_point_gap_m':protected,
  'PC19_buffered_gap_m':road.Distance(PC19),'P75_D_reserve_gap_m':road.Distance(drive),'P75_W_reserve_gap_m':road.Distance(walk),
  'held_chainage_reservation_point_gap_m':road.Distance(line(held_gap))}
 assert within<.002,(branch,within)
 assert disjoint<.0001,(branch,disjoint)
 assert not any(overlap>1e-7 for overlap in [area(road,cg),area(road,drive),area(road,walk),area(road,PC19)]),(branch,report)
 assert protected>6.26 and road.Distance(line(held_gap))>1.0,(branch,report)
 both.append(road)
assert area(both[0],both[1])<1e-8
old=canon(A['MacroFormationCollision']); new=canon(B['MacroFormationCollision'])
same=sum((old&new).values())
patch=built=both[0].Union(both[1]).Union(cg)
r,_=merged([t for t,n in (old-new).items() for dummy in range(n)])
a,_=merged([t for t,n in (new-old).items() for dummy in range(n)])
report['unchanged_macro_triangles_exact']=same
report['new_floor_vs_remaining_local_macro_overlap_m2']=area(patch,a)
report['partition_projected_difference_m2']=r.SymmetricDifference(a.Union(patch)).GetArea()
assert report['new_floor_vs_remaining_local_macro_overlap_m2']<.003,report
assert report['partition_projected_difference_m2']<.006,report
for k in A:
 if k!='MacroFormationCollision':assert A[k]==B[k],k
blockers={k:poly(v) for k,v in native['audited_blocker_footprints'].items()}
wheel={k:v for k,v in blockers.items() if k.endswith("_WheelStop")}
assert set(wheel)=={f"P75_{i:02d}_WheelStop" for i in range(1,5)},wheel
strict=[]
transfer=poly(items["P75-05"]['geometry']['coordinates'][0])
for k,v in sorted(wheel.items()):
    bay=poly(items[k[:6].replace("_","-")]['geometry']['coordinates'][0])
    assert area(v,bay)>v.GetArea()-1e-6 and area(v,F)<1e-8 and area(v,transfer)<1e-8
    strict.append({"id":k,"actual_rear_gap_m":v.Distance(F),"actual_transfer_gap_m":v.Distance(transfer)})
d=blockers["P75DriveHold"]
assert area(d,cg)>d.GetArea()-1e-6 and area(d,F)<1e-8 and area(d,transfer)<1e-8
report["P75_drive_blocker_actual_width_m"]=hypot(*(x-y for x,y in zip(native["audited_blocker_footprints"]["P75DriveHold"][0],native["audited_blocker_footprints"]["P75DriveHold"][1])))
report["P75_ordinary_wheel_stops"]=strict
print(json.dumps(report,indent=2))
