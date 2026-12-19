"""Planar check only: separately verify the exact trial's width and terminals."""
import bisect, json, math, pathlib, sys
from osgeo import ogr
d=pathlib.Path(sys.argv[1])
read=lambda n:json.loads((d/n).read_text())
profile=next(p['stations_m_x_z_y'] for p in read('Breakwater_Docks_R7_1_Terrain_and_Levels.json')['road_profiles'] if p['id']=='E05')
rt=next(p for p in read('R7_4_Integration_and_Stunt_Register.json')['ground_stunt_assembly_register'] if p['id']=='RT18')
traffic=read('R7_2_Traffic_and_Detail_Register.json')
j19=next(p for p in traffic['junctions'] if p['id']=='J19')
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
e03=next(x for x in plan['items'] if x['id']=='E03')
pc18=next(x for x in traffic['physical_crossing_candidates'] if x['id']=='PC18')
stations=[11+i*.025 for i in range(721)]
formation=poly([side(s,6.11) for s in stations]+[side(s,-6.11) for s in reversed(stations)])
hard_stations=[12.25+i*.025 for i in range(621)]
asphalt=poly([side(s,3.5) for s in hard_stations]+[side(s,-3.5) for s in reversed(hard_stations)])
p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(*j19['point_xz'])
e=poly(rt['envelope_polygon_xz'])
bound=line(rt['envelope_polygon_xz']).Buffer(.09)
access=line(rt['access_link_xz'])
out={'source_formation_m2':formation.GetArea(),'source_asphalt_m2':asphalt.GetArea(),'RT18_filled_m':formation.Distance(e),'RT18_binding_m':formation.Distance(bound),'RT18_access_m':formation.Distance(access),'J19_center_m':formation.Distance(p),'J19_hold_chainage_margin_m':11.-8.,'PC18_ribbon_m':formation.Distance(line(pc18['ends'][0]).Buffer(6.)),'E03_corridor_m':formation.Distance(line(e03['points']).Buffer(e03['width']*.5+.65))}
print(json.dumps(out)); assert formation.IsValid() and asphalt.IsValid() and min(out['RT18_filled_m'],out['RT18_binding_m'],out['RT18_access_m'])>.59 and min(out['PC18_ribbon_m'],out['E03_corridor_m'])>0.
