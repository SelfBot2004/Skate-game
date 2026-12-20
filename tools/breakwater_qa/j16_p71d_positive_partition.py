"""Projected J16 footway replacement screen, not proof of a native weld."""
import json
import math
import struct

from east_link_reservations import guards
from e03_west_footprint import union
from j16_p71d_grade_screen import ease, footprint, g, profile
from j16_p71d_positive_footway_emit import established
from next_road_spans import get


def center(s):
    # Match the source cubic Hermite stencil before explicit f32 packing.
    for i, (a, b) in enumerate(zip(profile, profile[1:]), 1):
        if s>b[0] and i<len(profile)-1:
            continue
        p, n = profile[max(0,i-2)], profile[min(i+1,len(profile)-1)]
        span = b[0]-a[0]
        t = max(0,min(1,(s-a[0])/span))
        h=(2*t**3-3*t*t+1,t**3-2*t*t+t,-2*t**3+3*t*t,t**3-t*t)
        return tuple(h[0]*a[j]+h[1]*(b[j]-p[j])*span/(b[0]-p[0])
                     +h[2]*b[j]+h[3]*(n[j]-a[j])*span/(n[0]-a[0]) for j in (1,2))
    raise ValueError('Missing E04 survey section')


def source_xz(s,u):
    x,z=center(s)
    p,q=center(s-.12),center(s+.12)
    a,b=q[0]-p[0],q[1]-p[1]
    d=math.hypot(a,b)
    return x-u*b/d,z+u*a/d


def point(s,u):
    return [struct.unpack('<f',struct.pack('<f',x))[0] for x in source_xz(s,u)]


def patch(rows,u,v):
    return union([[point(a,u),point(b,u),point(b,v),point(a,v)] for a,b in zip(rows,rows[1:])])


def world_macro(x,z):
    x=(x-g['x_origin'])/g['step']
    z=(z-g['z_origin'])/g['step']
    i,j=math.floor(x),math.floor(z)
    x-=i
    z-=j
    r=g['rows_z_cols_x']
    a,b,c,d=r[j][i],r[j][i+1],r[j+1][i],r[j+1][i+1]
    return a+(b-a)*x+(c-a)*z if x+z<=1 else d+(c-d)*(1-x)+(b-d)*(1-z)


def run():
    seam=[14.25+i*.25 for i in range(6)]
    before=[8.5+i*.05 for i in range(115)]+[14.25]
    old=patch(seam,3.16,4.96)
    prefix=patch(before,3.16,4.96)
    replacement=patch(seam,3.16,4.96)
    total=prefix.Union(replacement)
    underfill=old.Difference(footprint(8.5,15.5,3.16,4.96)).GetArea()
    p=guards('E04',get('R7_2_Traffic_and_Detail_Register.json'))
    neighbours={k:patch(seam,u,v).Intersection(replacement).GetArea() for k,u,v in
                [('hard',-3.,3.),('toe',3.,3.16),('outer',4.96,5.61)]}
    steps=[]
    for s in seam:
        for u in (3.16,4.96):
            x,z=point(s,u)
            y=established(s,u)
            q=ease((15.5-s)/1.25)
            old_y=(1-q)*y+q*world_macro(x,z)
            steps.append((abs(y-old_y),s,u,y,old_y))
    assert total.IsValid() and total.GetGeometryName()=='POLYGON'
    assert old.SymDifference(replacement).GetArea()==0 and prefix.Intersection(old).GetArea()==0
    assert not any(neighbours.values())
    nearest=sorted((total.Distance(guard),k) for k,guard in p.items())
    assert nearest[0][0]>=.40
    return dict(scope='PROJECTED_SOURCE_PROFILE_EMULATION_ONLY_NEIGHBOUR_HEIGHT_STEP_BLOCKS_MOUNT',
        old_fade_total_m2=old.GetArea(),straight_old_fade_uncovered_m2=underfill,
        replacement_symmetric_difference_m2=old.SymDifference(replacement).GetArea(),
        prefix_overlap_old_fade_m2=prefix.Intersection(old).GetArea(),retained_neighbour_overlap_m2=neighbours,
        proposed_area_m2=total.GetArea(),nearest_protected_m=nearest[:4],
        max_retained_neighbour_height_step_m_s_u=max(steps),terminal_pin_errors=steps[-2:],
        old_fade_xz_stations=[[s,point(s,3.16),point(s,4.96)] for s in seam])


if __name__=='__main__':
    print(json.dumps(run(),indent=2))
