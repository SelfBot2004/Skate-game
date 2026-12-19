#!/usr/bin/python3
from osgeo import ogr
import sys,json,collections
from pathlib import Path
src=Path(sys.argv[1])
geo=json.load(open(sys.argv[2]))
n=json.load(open(sys.argv[3]))
items={x["id"]:x for x in json.load(open(src/"Breakwater_Docks_Masterplan_R7_1.json"))["items"]}
pc=next(x for x in json.load(open(src/"R7_2_Traffic_and_Detail_Register.json"))["physical_crossing_candidates"] if x["id"]=="PC37")
def shape(points):
 r=ogr.Geometry(ogr.wkbLinearRing)
 for x,z in points+[points[0]]:r.AddPoint_2D(x,z)
 p=ogr.Geometry(ogr.wkbPolygon);p.AddGeometry(r)
 return p
def rect(a,b):
 return shape([(a[0],a[2]),(b[0],a[2]),(b[0],b[2]),(a[0],b[2])])
def line(pts):
 p=ogr.Geometry(ogr.wkbLineString)
 for x,z in pts:p.AddPoint_2D(x,z)
 return p
def union(seq):
 m=ogr.Geometry(ogr.wkbMultiPolygon)
 for q in seq:
  if q.GetArea()>1e-10:m.AddGeometry(q)
 return m.UnionCascaded()
def area(a,b):return a.Intersection(b).GetArea()
tri=[]
for k,v in geo["candidate"].items():
 if not k.startswith("N02"):continue
 for i in range(0,len(v),3):tri.append(shape([(x,z) for x,y,z in v[i:i+3]]))
road=union(tri)
pc_trace=line(pc["ends"][0]).Buffer(0.5)
acc_out=[[max(x,-185.),z] for x,z in items["ACC-B10"]["points"]]
acc=line(acc_out).Buffer(1).Intersection(rect([-185,0,130],[-170,0,169]))
truck=rect([-180.4,0.,157.125],[-158.6,0.,160.075])
staff_pad=rect([-185,0,156.1],[-183.5,0,157.9])
scope=("B10InteriorDetails/","B10NorthServiceDetails/","B10WindowFitout/","B10RoofKit/","Y08IsolationEquipment/")
results={}
for prefix in scope:
 boxes=[q["bounds"] for q in n["visuals"] if q["path"].startswith(prefix)]
 plan=union([rect(*box) for box in boxes])
 result={"actual_road_plan_clearance_m":plan.Distance(road),"actual_road_visual_projection_overlap_m2":area(plan,road),"pc37_trace_buffer_clearance_m":plan.Distance(pc_trace),
  "staff_plan_overlap_m2":area(plan,acc),"landing_plan_overlap_m2":area(plan,staff_pad),
  "reference_truck_envelope_plan_gap_m":plan.Distance(truck)}
 if prefix=="Y08IsolationEquipment/":
  solids=union([rect(*box) for p in n["colliders"] if p["path"].startswith(prefix) for box in p["bounds"]])
  result["physical_vehicle_sweep_gap_m"]=solids.Distance(truck)
  assert solids.Distance(truck)>0.575
 if prefix=="B10RoofKit/":
  odds=[box[0][1] for box in boxes if area(rect(*box),road)>0.000001]
  result["overlapping_N02_min_height_m_world"]=min(odds) if odds else None
 assert result["pc37_trace_buffer_clearance_m"]>0
 # No deep intrusion into the reserved B10 exterior landing.
 for name, footprint in (("landing",staff_pad),("staff",acc)):
  projections=[box[0][1] for box in boxes if area(rect(*box),footprint)>1e-6]
  world=min(projections,default=None)
  result[f"lowest_mesh_projection_over_{name}_m_world"]=world
  if world is not None:
   # Intentional high fascia only; a downpipe or low part projecting into a held approach is a failure.
   assert prefix=="B10RoofKit/" and world-0.874>=2.8,(prefix,name,world)
 assert result["actual_road_visual_projection_overlap_m2"]<1e-6
 results[prefix]=result
print(json.dumps(results,indent=2))
