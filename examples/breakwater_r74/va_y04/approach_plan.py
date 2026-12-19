#!/usr/bin/env python3
"""Read-only R7.4 LU02 plan survey. No geometry, permissions or access changes."""
import argparse, json, math
from pathlib import Path

def segments(v):
    return list(zip(v,v[1:]))
def sub(a,b): return (a[0]-b[0],a[1]-b[1])
def cross(a,b): return a[0]*b[1]-a[1]*b[0]
def dot(a,b): return a[0]*b[0]+a[1]*b[1]
def clamp(x,a,b): return max(a,min(x,b))
def mix(a,b,t): return tuple(v+(w-v)*t for v,w in zip(a,b))
def pointseg(p,a,b):
    w=sub(b,a)
    t=clamp(dot(sub(p,a),w)/dot(w,w),0,1) if a!=b else 0.
    return math.dist(p,mix(a,b,t))
def segseg(a,b,c,d):
    ab=sub(b,a); cd=sub(d,c); ac=sub(c,a)
    det=cross(ab,cd)
    if abs(det)>1e-12 and 0<=cross(ac,cd)/det<=1 and 0<=cross(ac,ab)/det<=1:
        return 0.
    return min(pointseg(a,c,d),pointseg(b,c,d),pointseg(c,a,b),pointseg(d,a,b))
def rect(b):
    x,z,u,v=b
    return [(x,z),(u,z),(u,v),(x,v),(x,z)]
def contains(p,poly):
    if min(pointseg(p,*s) for s in segments(poly))<1e-9: return True
    x,z=p
    return bool(sum((a[1]>z)!=(b[1]>z) and x<a[0]+(b[0]-a[0])*(z-a[1])/(b[1]-a[1]) for a,b in segments(poly))%2)
def distance(a,b):
    return min(segseg(*s,*t) for s in segments(a) for t in segments(b))
def polygon_distance(line,p):
    if any(contains(q,p) for q in line): return 0.
    return distance(line,p)

p=argparse.ArgumentParser()
p.add_argument('plan_dir',type=Path)
p.add_argument('--output',type=Path,required=True)
args=p.parse_args()
def load(f):return json.loads((args.plan_dir/f).read_text())
plan=load('Breakwater_Docks_Masterplan_R7_1.json')
r73=load('R7_3_Whole_Map_Corrections.json')
r74=load('R7_4_Integration_and_Stunt_Register.json')
objects={i['id']:i.copy() for i in plan['items']}
for new in r73['point_and_path_edits']:
 if new['id'] in objects: objects[new['id']].update(new)
reserved=next(r for r in r73["vehicle_apron_connectors"] if r["id"]=="VA-Y04")
controls=next(r for r in r74["terrain_profile_overrides"] if r["id"]=="VA-Y04")
assert reserved["road"]=="N04" and reserved["yard"]=="Y04" and reserved["width"]==controls["width_m"]==6
A,B=reserved["points"]
assert tuple(A)==tuple(controls["stations_m_x_z_y"][0][1:3])
assert tuple(B)==tuple(controls["stations_m_x_z_y"][-1][1:3])
x0,z0=B
delta=sub(A,B)
l=math.hypot(*delta)
f=[x/l for x in delta]
n=(-f[1],f[0])
width=float(reserved["width"])/2
r0,r1=min(segments(objects["N04"]["points"]),key=lambda s:pointseg(A,*s))
rd=sub(r1,r0)
rlen=math.hypot(*rd)
rn=(-rd[1]/rlen,rd[0]/rlen) # west-facing N04 outward normal
keep_m=5.75 # 3.50m indicative carriageway + 2.25m reserved unbuilt verge/footway
def corners(u):
 c=tuple(B[i]+n[i]*u for i in (0,1))
 west=tuple(c[i]+f[i]*(x0-c[0])/f[0] for i in (0,1))
 east=tuple(c[i]+f[i]*(keep_m-dot(sub(c,r0),rn))/dot(f,rn) for i in (0,1))
 return west,east
a,b=corners(-width); d,c=corners(width)
poly=[a,b,c,d,a]
def to_poly_dist(o):
 if o['kind']=='rect': return polygon_distance(rect(o['bounds']),poly) if not contains(poly[0], rect(o['bounds'])) else 0.
 if o['kind']=='line': return polygon_distance(o['points'],poly)-o.get('width',0.)/2.
 if o['kind']=='point': return 0 if contains(o['point'],poly) else min(pointseg(o['point'],*s) for s in segments(poly))-o.get('radius_m',.0)
 return math.inf
mins={}
for i,o in objects.items():
 if i in ('Y04','N04') or o['layer'] not in ('roads','buildings','rail','paths','skate_routes','stunt_envelopes','waste','props','drainage'):
  continue
 k=to_poly_dist(o)
 key=o['layer']
 if k<mins.get(key,(math.inf,))[0]:mins[key]=(k,i)
assert all(v[0]>0 for v in mins.values()),mins
for rr in r74["ground_stunt_assembly_register"]:
 pts=rr["envelope_polygon_xz"]
 k=polygon_distance([*pts,pts[0]],poly) if not contains(poly[0],[*pts,pts[0]]) else 0.
 if k<mins.get("R7.4 ground stunts",(math.inf,))[0]:
  mins["R7.4 ground stunts"]=(k,rr["id"])
assert mins["R7.4 ground stunts"][0]>0
cm=mix(b,c,.5)
used_length=math.dist(B,cm)
e1,e2=mix(a,d,.5),cm
area=abs(sum(cross(a,b) for a,b in segments(poly)))/2
results=dict(note="Held VA-Y04 outer service approach; no N04 tie-in or gate opening", mouth_xz=B, source_road_anchor_xz=A,
 width_m=2*width, nominal_length_m=used_length, area_m2=area,
 corridor_outline_xz=poly[:-1], reserved_n04_baseline=[r0,r1], reserved_road_center_buffer_m=keep_m,
 clear_road_edge_to_new_cap_m=keep_m-float(objects["N04"]["width"])/2,
 nearest_mapped_footprint_clear_m=mins,
 road_approach_status="held at protected cap; no road centerline or verge construction")
args.output.write_text(json.dumps(results,indent=2)+"\n")
print(json.dumps(results,indent=2))
