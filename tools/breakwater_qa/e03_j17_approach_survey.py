from osgeo import ogr
import math,bisect,json,pathlib
base=pathlib.Path('docs/breakwater-docks/R7.1')
read=lambda n:json.loads((base/n).read_text())
r=read('Breakwater_Docks_R7_1_Terrain_and_Levels.json')
profile=next(p['stations_m_x_z_y'] for p in r['road_profiles'] if p['id']=='E03')
profile_s=[p[0] for p in profile]
def axis(s):
 i=bisect.bisect_left(profile_s,s)
 a,b=profile[i-1:i+1]
 l,r=profile[max(0,i-2)],profile[min(i+1,len(profile)-1)]
 ds=b[0]-a[0]; t=(s-a[0])/ds
 return tuple((2*t**3-3*t**2+1)*a[k]+(t**3-2*t*t+t)*(b[k]-l[k])*ds/(b[0]-l[0])+(-2*t**3+3*t*t)*b[k]+(t**3-t*t)*(r[k]-a[k])*ds/(r[0]-a[0]) for k in (1,2))
def side(s,u):
 p=axis(s); a,b=axis(s-.12),axis(s+.12); dx,dz=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dz)
 return (p[0]-u*dz/l,p[1]+u*dx/l)
def line(coords):
 g=ogr.Geometry(ogr.wkbLineString)
 for p in coords:g.AddPoint_2D(*p)
 return g
def poly(coords):
 ring=ogr.Geometry(ogr.wkbLinearRing)
 for p in coords:ring.AddPoint_2D(*p)
 ring.CloseRings(); g=ogr.Geometry(ogr.wkbPolygon);g.AddGeometry(ring);return g
plan=read('Breakwater_Docks_Masterplan_R7_1.json')
traffic=read('R7_2_Traffic_and_Detail_Register.json')
overlay=read('R7_4_Integration_and_Stunt_Register.json')
for start,end in [(197.5,224.5)]:
 stations=[start+.025*i for i in range(round((end-start)/.025)+1)]
 formation=poly([side(s,6.11) for s in stations]+[side(s,-4.33) for s in reversed(stations)])
 assert formation.IsValid() and abs(formation.GetArea()-284.295902)<0.001
 print(start,end,formation.GetArea(),formation.IsValid())
 for row in plan['items']:
  if row['id']=='E03':continue
  if row.get('bounds'):
   x,z,u,v=row['bounds'];g=poly([(x,z),(u,z),(u,v),(x,v)])
  elif row.get('geometry',{}).get('type')=='Polygon':g=poly(row['geometry']['coordinates'][0])
  elif len(row.get('points',[]))>1:g=line(row['points']).Buffer(row.get('width',.02)/2)
  else:continue
  dist=formation.Distance(g)
  assert g.Intersection(formation).GetArea()<1e-9, row["id"]
  if row["id"]=="W6-B21": assert dist>=0.60
  if dist<5:print(row['id'],row['layer'],round(dist,4),round(g.Intersection(formation).GetArea(),4))
 for row in overlay['ground_stunt_assembly_register']:
  g=poly(row['envelope_polygon_xz'])
  d0=formation.Distance(g);d1=formation.Distance(line(row['access_link_xz']))
  assert min(d0,d1)>0.55, row["id"]
  if min(d0,d1)<5:print(row['id'],round(d0,4),round(d1,4))
 for row in traffic['physical_crossing_candidates']:
  if row['road']=='E03' and row['id'] in ('PC05','PC33'):print(row['id'],formation.Distance(line(row['ends'][0])),row['chainage_m'])
