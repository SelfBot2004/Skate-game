import json,math
from road_followup_audit import reserve_geometry,mk_index
from next_road_spans import geometry,footprint_checks,polygon
r=mk_index()["N07"]; p=r["profile"]
core,w,land=reserve_geometry();g=core|w["N07"];g.pop("N07",None)
idx=[(k,v,v.GetEnvelope()) for k,v in g.items()]
def ease(t):
 t=min(1,max(0,t));return t*t*t*(10+t*(-15+6*t))
def ground(s):
 for i in range(1,len(p)):
  a,b=p[i-1],p[i]
  if s>b[0] and i<len(p)-1: continue
  ds=b[0]-a[0];t=min(1,max(0,(s-a[0])/ds)); prev=p[max(0,i-2)];nxt=p[min(i+1,len(p)-1)]
  return [(2*t**3-3*t*t+1)*a[k]+(t**3-2*t*t+t)*(b[k]-prev[k])*ds/(b[0]-prev[0])+(-2*t**3+3*t*t)*b[k]+(t**3-t*t)*(nxt[k]-a[k])*ds/(nxt[0]-a[0]) for k in (1,2)]
def bump(s,amp):return amp*(ease((s-65)/8.75)-ease((s-76.5)/9.0))
def model(s,amp):
 x,z=ground(s)
 return x+bump(s,amp),z
def vec(s,amp):
 a,b=model(s-.12,amp),model(s+.12,amp)
 d=(a[1]-b[1],b[0]-a[0])
 return tuple(x/math.hypot(*d) for x in d)
def design(lo,hi,amp,neck):
 l,r,rs=[],[],[]
 for i in range(round((hi-lo)*40)+1):
  s=lo+i/40;c=model(s,amp);d=vec(s,amp)
  w=3.83-(3.83-neck)*(ease((s-70.)/3.)-ease((s-77.)/4.))
  e=3.83+1.78*ease((s-75.)/3.25)
  l.append(tuple(x+z*e for x,z in zip(c,d)));r.append(tuple(x-z*w for x,z in zip(c,d)))
  ba,bb,bc=model(s-.08,amp),model(s,amp),model(s+.08,amp)
  det=abs((bb[0]-ba[0])*(bc[1]-ba[1])-(bb[1]-ba[1])*(bc[0]-ba[0]))
  if det>1e-9:rs.append(math.dist(ba,bb)*math.dist(bb,bc)*math.dist(ba,bc)/(2*det))
 return polygon(l+r[::-1]),min(rs)
fit,radius=design(15.,102.75,.95,3.48)
raw,_=design(15.,102.75,0.,3.83)
assert fit.IsValid() and land.Contains(fit) and radius>11.
d=footprint_checks(fit,idx,5.)
assert d[0][0]>.4 and raw.Intersects(g["W6-B05"])
print(json.dumps(dict(scope="Opt-in coordinated B05 verge; no pedestrian corridor or registered crossing released.",
    new_s_m=[72.,78.25],combined_hard_s_m=[16.25,101.5],new_survey_m=6.25,retained_asphalt_width_m=6.,
    local_east_axis_shift_max_m=.95,shift_support_s_m=[65.,85.5],minimum_section_radius_m=round(radius,6),
    ties_native_outer_pc07_and_access_closed=True,minimum_west_formation_halfwidth_m=3.48,
    footprint_distance_m={n:round(v,6) for v,n in d},
    no_shift_W6_B05_intersection_m2=round(raw.Intersection(g["W6-B05"]).GetArea(),6)),indent=2))
