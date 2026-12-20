#!/usr/bin/env python3
"""Held J16 driveway grade screening; raw survey, not native support."""
import json
import math
from itertools import pairwise
from osgeo import ogr
from next_road_spans import get, polygon

plan=get("Breakwater_Docks_Masterplan_R7_1.json")
levels=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
items={q["id"]:q for q in plan["items"]}
profile=next(q["stations_m_x_z_y"] for q in levels["road_profiles"] if q["id"]=="E04")
g=levels["grid"]
grid=g["rows_z_cols_x"]
a,b=items["E04"]["points"][:2]
length=math.dist(a,b)
dx,dz=((v-u)/length for u,v in zip(a,b))


def xy(s,u):
    return a[0]+s*dx-u*dz,a[1]+s*dz+u*dx


def macro(s,u):
    x,z=xy(s,u)
    x=(x-g["x_origin"])/g["step"]
    z=(z-g["z_origin"])/g["step"]
    i,j=math.floor(x),math.floor(z)
    x-=i
    z-=j
    p,q,r,t=grid[j][i],grid[j][i+1],grid[j+1][i],grid[j+1][i+1]
    return p+(q-p)*x+(r-p)*z if x+z<=1 else t+(r-t)*(1-x)+(q-t)*(1-z)


def road_y(s,u):
    for lo,hi in pairwise(profile):
        if lo[0]<=s<=hi[0]:
            t=(s-lo[0])/(hi[0]-lo[0])
            d=abs(u)
            return lo[-1]+t*(hi[-1]-lo[-1])-.02*(d*d/.48 if d<.24 else d-.12)
    raise ValueError("Outside authored E04 profile")


def ease(t):
    t=min(1,max(0,t))
    return t*t*(3-2*t)


def target(s,u):
    delta=.04*ease((s-5)/3.5)
    if u>=-3:
        paved=road_y(s,u)+delta*(max(0,-u)/3)**2
    else:
        h0,h1=road_y(s,-3)+delta,macro(s,-4)
        m0=-.02+2*delta/3
        m1=(macro(s,-4.00001)-macro(s,-3.99999))/.00002
        t=-u-3
        paved=(2*t**3-3*t*t+1)*h0+(t**3-2*t*t+t)*m0+(-2*t**3+3*t*t)*h1+(t**3-t*t)*m1
    q=ease((s-12.5)/1.75)
    return paved*(1-q)+q*macro(s,u)


def section(s0,s1,u0,u1):
    nx,nz=round((s1-s0)/.05),round((u1-u0)/.05)
    pts=[[(s:=s0+(s1-s0)*i/nx,u:=u0+(u1-u0)*j/nz,target(s,u))
          for j in range(nz+1)] for i in range(nx+1)]
    peak=(0.,0.,0.)
    for i in range(nx):
        for j in range(nz):
            a,b,c,d=pts[i][j],pts[i+1][j],pts[i][j+1],pts[i+1][j+1]
            for p,q,r in ((a,b,c),(d,c,b)):
                gs=(q[2]-p[2])/(q[0]-p[0])
                gu=(r[2]-p[2])/(r[1]-p[1])
                peak=max(peak,(math.hypot(gs,gu),p[0],p[1]))
    return dict(triangles=2*nx*nz,peak_resultant_ratio_s_u=peak)


def old_fade(s,u):
    q=ease((15.5-s)/1.25)
    return road_y(s,u)*(1-q)+macro(s,u)*q


def footprint(s0,s1,u0,u1):
    return polygon([xy(s,u) for s,u in ((s0,u0),(s1,u0),(s1,u1),(s0,u1))])


def run():
    court=ogr.CreateGeometryFromJson(json.dumps(items["P71"]["geometry"]))
    apron=footprint(8.5,13.5,-4,-3).Difference(court)
    hard=footprint(8.5,14.25,-3,3)
    old=footprint(14.25,15.5,-3,3)
    assert apron.Intersection(court).GetArea()==0 and hard.Intersection(old).GetArea()==0
    fade={str(u):max((abs((old_fade(s+1e-6,u)-old_fade(s-1e-6,u))/2e-6),s)
        for s in [14.251+i*.005 for i in range(250)]) for u in (-3.,0.,3.)}
    aq,hq=section(8.5,13.5,-4,-3),section(8.5,14.25,-3,3)
    assert max(aq["peak_resultant_ratio_s_u"][0],hq["peak_resultant_ratio_s_u"][0])<.053
    assert fade["-3.0"][0]>.053
    return dict(status="HELD_PLAN_ONLY_OLD_FADE_OVER_GRADE",
        apron=aq,hard=hq,apron_polygon_wkt=apron.ExportToWkt(),hard_polygon_wkt=hard.ExportToWkt(),
        apron_court_overlap_m2=apron.Intersection(court).GetArea(),
        new_old_fade_overlap_m2=hard.Intersection(old).GetArea(),
        court_edge_pin_max_error_m=max(abs(target(8.5+i*.05,-4)-macro(8.5+i*.05,-4)) for i in range(101)),
        fade_edge_pin_max_error_m=max(abs(target(14.25,-3+i*.05)-macro(14.25,-3+i*.05)) for i in range(121)),
        old_fade_max_longitudinal_ratio_s_by_u=fade)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
