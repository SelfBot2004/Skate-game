#!/usr/bin/python3
"""R7 network screening only. Footprints flag where later engineering is needed, not defects/permissions."""
import json,math,sys,collections
from pathlib import Path
from osgeo import ogr
D=Path(sys.argv[1])
def load(name):return json.load(open(D/name))
p=load('Breakwater_Docks_Masterplan_R7_1.json');r2=load('R7_2_Traffic_and_Detail_Register.json');r3=load('R7_3_Whole_Map_Corrections.json');r4=load('R7_4_Integration_and_Stunt_Register.json')
terrain=load('Breakwater_Docks_R7_1_Terrain_and_Levels.json')
roads={q['road']:q for q in r2['roads']}
profiles={q['id']:q for q in terrain['road_profiles']}
over={q['id']:q for q in r4['terrain_profile_overrides']}
edits={q['id']:q for q in r3['point_and_path_edits']}
hard={'buildings','yards','parking','waste','stunt_envelopes','rail','ship'}
access={'paths','skate_routes','parking_access','crossings'}
def line(xs):
 l=ogr.Geometry(ogr.wkbLineString)
 for x,z in xs:l.AddPoint_2D(x,z)
 return l
def polygon(xs):
 r=ogr.Geometry(ogr.wkbLinearRing)
 for x,z in xs+[xs[0]]: r.AddPoint_2D(x,z)
 g=ogr.Geometry(ogr.wkbPolygon);g.AddGeometry(r)
 return g
def projected(obj):
 if obj['id'] in over:
  q=over[obj['id']]
  if q.get("width_m"):
   return line([(x,z) for s,x,z,y in q['stations_m_x_z_y']]).Buffer(q["width_m"]*.5)
 if obj.get('bounds'):
  a,b,c,d=obj['bounds'];return polygon([(a,b),(c,b),(c,d),(a,d)])
 if obj.get('geometry'):
  return ogr.CreateGeometryFromJson(json.dumps(obj['geometry']))
 if len(obj.get('points',[]))>1 and obj.get('width'):
  pts=edits.get(obj['id'],{}).get('points',obj['points'])
  return line(pts).Buffer(obj['width']*.5)
 return None
def sarea(g):
 if g is None or g.IsEmpty():return 0.
 if g.GetGeometryName() in {'POLYGON','MULTIPOLYGON'}:return g.GetArea()
 return sum(sarea(g.GetGeometryRef(i)) for i in range(g.GetGeometryCount()))
def overlap(a,b):return sarea(a.Intersection(b))
def sampled(rows,s):
 if s<=rows[0][0]:return tuple(rows[0][1:3])
 if s>=rows[-1][0]:return tuple(rows[-1][1:3])
 for l,u in zip(rows,rows[1:]):
  if l[0]<=s<=u[0]:
   t=(s-l[0])/(u[0]-l[0])
   return tuple(l[i]+t*(u[i]-l[i]) for i in (1,2))
def path(rows,a,b):
 return [sampled(rows,a)]+[tuple(x[1:3]) for x in rows if a<x[0]<b]+[sampled(rows,b)]
def bbox_intersects(a,b):
 ax,Ax,az,Az=a.GetEnvelope();bx,Bx,bz,Bz=b.GetEnvelope()
 return ax<Bx and Ax>bx and az<Bz and Az>bz
def near_chainage(rows,interval,p):
 l=ogr.Geometry(ogr.wkbPoint);l.AddPoint_2D(p[0],p[1]);out=[]
 for s in [interval[0]+(interval[1]-interval[0])*i/500 for i in range(501)]:
  q=sampled(rows,s);out.append((math.hypot(q[0]-p[0],q[1]-p[1]),s))
 return round(min(out)[1],2)
objects=[]
for q in p['items']:
 if q['layer'] not in hard|access:continue
 g=projected(q)
 if g is not None and not g.IsEmpty():objects.append((q['id'],q['layer'],g))
obj_ids={q[0] for q in objects}
for id,q in over.items():
 if id not in obj_ids and q.get('width_m'):
  g=line([(x,z) for s,x,z,y in q['stations_m_x_z_y']]).Buffer(q['width_m']*.5)
  objects.append((id,'R74_reserved_links',g))
hard_rows=[]; accessory_rows=[]; road_pairs=[]; per_road={}; surveyed={}; eligible={}; spans={}
for id,q in roads.items():
 if id not in profiles:continue
 rows=(over.get(id) or profiles[id])['stations_m_x_z_y']
 active=[(x['from_m'],x['to_m']) for x in q['sections'] if x['type']!='hold' and x['to_m']-x['from_m']>.20]
 spans[id]=active
 lane=q['width_m']*.5
 whole=line(path(rows,0,rows[-1][0]))
 eligible[id]=whole.Buffer(lane+2.61)
 surveyed[id]=whole.Buffer(lane)
 segment_bounds=[]
 for a,b in active:
  wire=line(path(rows,a,b))
  road=wire.Buffer(lane)
  works=wire.Buffer(lane+2.61)
  for oid,kind,piece in objects:
   if not bbox_intersects(works,piece):continue
   area=overlap(works,piece)
   if area<=.06:continue
   ca=overlap(road,piece)
   inter=works.Intersection(piece).Centroid()
   loc=near_chainage(rows,(a,b),(inter.GetX(),inter.GetY()))
   row={'road':id,'target':oid,'kind':kind,'near_station':loc,'possible_paved_overlap_m2':round(ca,4),
        'possible_full_assembly_overlap_m2':round(area,4),'survey_interval_m':[a,b]}
   (hard_rows if kind in hard else accessory_rows).append(row)
 per_road[id]={'length_m':q['length_m'],'known_hold_count':sum(1 for x in q['sections'] if x['type']=='hold'),
               'nominal_nonhold_interval_count':len(active)}
for a,b in [(a,b) for a in roads for b in roads if a<b and a in surveyed and b in surveyed]:
 if not bbox_intersects(surveyed[a],surveyed[b]):continue
 ov=overlap(surveyed[a],surveyed[b])
 if ov<.20:continue
 jun=[q["id"] for q in r2['junctions'] if a in q["roads"] and b in q["roads"]]
 road_pairs.append({"pair":[a,b],"raw_paved_overlap_m2":round(ov,4),"catalogued_junctions":jun,"planning_only":True})
for rr in (hard_rows,accessory_rows):
 rr.sort(key=lambda q:(-q['possible_paved_overlap_m2'],-q['possible_full_assembly_overlap_m2'],q['road'],q['target']))
road_pairs.sort(key=lambda q:(bool(q["catalogued_junctions"]),-q['raw_paved_overlap_m2']))
print(json.dumps({"scope":"Independent synthetic survey screen only; sampled profile, added 2.61m each side for full-width prospective strip (kerb+footway+feather); conservative closed round buffers may flag unbuilt corners; no access claims",
  "roads_screened":len(per_road),"source_hold_count":sum(q['known_hold_count'] for q in per_road.values()),
  "physical_crossing_reservation_count":len(r2["physical_crossing_candidates"]),"per_road":per_road,
  "hard_fit_risks":hard_rows,"path_access_review_risks":accessory_rows,"road_pair_risks":road_pairs},indent=2))
