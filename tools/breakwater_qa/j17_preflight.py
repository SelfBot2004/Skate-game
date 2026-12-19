import json, math
from pathlib import Path
from osgeo import ogr
D=Path('docs/breakwater-docks/R7.1')
def get(p): return json.loads((D/p).read_text())
def line(points):
 g=ogr.Geometry(ogr.wkbLineString)
 for x,z in points:g.AddPoint_2D(x,z)
 return g
def polygon(points):
 r=ogr.Geometry(ogr.wkbLinearRing)
 for x,z in points:r.AddPoint_2D(x,z)
 r.CloseRings()
 g=ogr.Geometry(ogr.wkbPolygon);g.AddGeometry(r)
 return g
def at(st,s):
 for a,b in zip(st,st[1:]):
  if a[0]-1e-6<=s<=b[0]+1e-6:
   t=(s-a[0])/(b[0]-a[0])
   return tuple(a[i]+t*(b[i]-a[i]) for i in (1,2,3))
 raise ValueError(s)

def authored_at(rows, s):
    """Match e02_center_at / e03_j17_approach_center_at interpolation."""
    for i, (a, b) in enumerate(zip(rows, rows[1:])):
        if s > b[0] and i < len(rows)-2:
            continue
        prev, nex = rows[max(0, i-1)], rows[min(len(rows)-1, i+2)]
        ds = b[0]-a[0]
        t = max(0., min(1., (s-a[0])/ds))
        pos = []
        for j in (1,2):
            da = (b[j]-prev[j])*ds/(b[0]-prev[0])
            db = (nex[j]-a[j])*ds/(nex[0]-a[0])
            pos.append((2*t**3-3*t*t+1)*a[j]+(t**3-2*t*t+t)*da
                       +(-2*t**3+3*t*t)*b[j]+(t**3-t*t)*db)
        return tuple(pos), a[3]+t*(b[3]-a[3])
    raise ValueError("Empty road profile")


def project(st,p):
 choices=[]
 for a,b in zip(st,st[1:]):
  dx,dz=b[1]-a[1],b[2]-a[2]
  if dx==dz==0:continue
  t=max(0,min(1,((p[0]-a[1])*dx+(p[1]-a[2])*dz)/(dx*dx+dz*dz)))
  s=a[0]+t*(b[0]-a[0])
  x,z,y=at(st,s)
  choices.append((math.dist(p,(x,z)),s,y))
 return min(choices)
def main():
 traffic=get('R7_2_Traffic_and_Detail_Register.json')
 plan=get('Breakwater_Docks_Masterplan_R7_1.json')
 terrain=get('Breakwater_Docks_R7_1_Terrain_and_Levels.json')
 staging=get('R74_Road_Staging_Public_Handoff.json')
 j=next(x for x in traffic['junctions'] if x['id']=='J17')
 corridors=[]
 print('PLANNING SCREEN ONLY: no opening, mesh, kerb, crossfall or swept path approval')
 for id in ('E02','E03'):
  r=next(x for x in traffic['roads'] if x['road']==id)
  st=next(x for x in terrain['road_profiles'] if x['id']==id)['stations_m_x_z_y']
  offset,s,y=project(st,j['point_xz'])
  a,b=next((x['from_m'],x['to_m']) for x in r['sections'] if x['type']=='hold' and x['from_m']-0.001<=s<=x['to_m']+0.001)
  ends=[at(st,a),at(st,b)]
  wire=line([ends[0][:2]]+[row[1:3] for row in st if a<row[0]<b]+[ends[1][:2]])
  corridors.append(wire.Buffer(r['width_m']/2+2.61))
  lower=[x['s_m'][1] for x in staging[id] if x['s_m'][1]<=a]
  upper=[x['s_m'][0] for x in staging[id] if x['s_m'][0]>=b]
  nearest=[round(a-max(lower),3) if lower else None,round(min(upper)-b,3) if upper else None]
  print(id,f'projected s={s:.3f} offset={offset:.3f} y={y:.3f}',f'hold={a:.3f}–{b:.3f}',f'endpoint grades y={ends[0][2]:.3f}/{ends[1][2]:.3f}',f'gap to held pavement lower/higher s={nearest}')
 combined=corridors[0].Union(corridors[1])
 print(f'nominal road owner overlap={corridors[0].Intersection(corridors[1]).GetArea():.3f} m² (rounded work envelopes, not pavement)')
 near=[]
 for x in plan['items']:
  if x['layer'] in ('roads',):continue
  if x.get('bounds'):
   a,b,c,d=x['bounds'];g=polygon([(a,b),(c,b),(c,d),(a,d)])
  elif x.get('geometry'):
   g=ogr.CreateGeometryFromJson(json.dumps(x['geometry']))
  elif len(x.get('points',[]))>1 and x.get('width'):
   g=line(x['points']).Buffer(x['width']/2)
  else:continue
  dist=g.Distance(combined)
  if 0<=dist<=10:near.append((dist,x['id'],x['layer'],g.Intersection(combined).GetArea()))
 for dist,id,kind,area in sorted(near):
  print(f'{id} {kind}: margin={dist:.3f} m, overlap={area:.3f} m²')
if __name__=='__main__': main()
