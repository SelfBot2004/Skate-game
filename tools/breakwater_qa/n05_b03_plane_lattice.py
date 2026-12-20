"""Bound exact local binary32 XYZ points on the two protected source facets."""
import json
import math
import struct
from pathlib import Path

Q=Path("docs/breakwater-docks/qa")
S=(65536,16777216,262144)

def iv(p):
    return tuple(round(struct.unpack("<f",struct.pack("<f",v))[0]*s) for v,s in zip(p,S))

def sub(a,b):
    return tuple(x-y for x,y in zip(a,b))

def cross(u,v):
    return tuple(u[(i+1)%3]*v[(i+2)%3]-u[(i+2)%3]*v[(i+1)%3] for i in range(3))

def run():
    rows=json.loads((Q/"n05-b03-full-source-export.json").read_text())
    result=[]
    for label,idx,q in [
        ("wide_ray",4411,(-195.991169912303,0,-37.3719237212998)),
        ("narrow_ray",4416,(-195.027603149414,0,-36.3965911865234)),
        ("notch_center",4416,(-195.0277099609375,0,-36.39659118652344)),
    ]:
        a,b,c=map(iv,next(r["vertices"] for r in rows if r["face_index"]==idx))
        nx,ny,nz=cross(sub(b,a),sub(c,a))
        x,_,z=iv(q)
        d=math.gcd(ny,nz)
        m=abs(ny)//d
        inv=pow(nz//d,-1,m)
        # Limit the nearest search by X; Z comes from the closest residue.
        candidates=[]
        for i in range(-8192,8193):
            r=-(nx*(x+i-a[0])+nz*(z-a[2]))
            if r%d:
                continue
            j=(r//d*inv)%m
            j=min((j,j-m),key=abs)
            candidates.append((math.hypot(i/S[0],j/S[2]),i,j))
        nearest=min(candidates,default=None)
        neighbor_count=0
        for _,i,j in candidates:
            if abs(i)<=128:
                neighbor_count+=sum(abs(j+m*k)<=128 for k in range(-1-256//m,2+256//m))
        nearest_xz=None if nearest is None else [(x+nearest[1])/S[0],(z+nearest[2])/S[2]]
        result.append(dict(label=label,face=idx,normal_integer=[nx,ny,nz],query_xz=[x/S[0],z/S[2]],
                           exact_nearby_count=neighbor_count,nearest_distance_m=None if nearest is None else nearest[0],
                           nearest_xz=nearest_xz,nearest_is_source_corner=nearest_xz in [
                               [p[0]/S[0],p[2]/S[2]] for p in (a,b,c)]))
    assert all(not row["exact_nearby_count"] for row in result)
    return {"scope":"BOUNDED_ALGEBRAIC_LATTICE_NOT_NEW_FLOOR_OR_NATIVE_SIGNATURE",
            "query_ulp_radius":[128,128],"x_search_radius_ulps":8192,"axes_integer_scales":S,"results":result}

if __name__=="__main__":
    print(json.dumps(run(),indent=2))
