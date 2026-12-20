"""Find globally nearest literal binary32 source-edge pins in the relocated mouth."""
import argparse
import base64
from fractions import Fraction as Q
from math import dist, floor, gcd
import hashlib
import json
from pathlib import Path
import zlib

from w402_east_actual_macro_audit import from_xyz
from w402_east_macro_shared_pin_screen import precise_x, segments, vec
from w402_lower_extension_screen import union
from next_road_spans import line

LX,LZ=32768,65536  # binades are [-512,-256) and [128,256)
AXIS=(-376,130)
D=(.02499219116020307,.9996876464081228)


def su(point):
    x,z=point[0]-AXIS[0],point[1]-AXIS[1]
    return float(x*D[0]+z*D[1]),float(-x*D[1]+z*D[0])


def pins(a,b,p):
    assert all(-512<=x<-256 and 128<=z<256 for x,z in (a,b))
    dx=(b[0]-a[0])*LX;dz=(b[1]-a[1])*LZ
    assert dx.denominator==dz.denominator==1
    count=gcd(abs(int(dx)),abs(int(dz)))
    q=sum(x*y for x,y in zip((p[0]-a[0],p[1]-a[1]),(b[0]-a[0],b[1]-a[1]))) / sum((v-u)**2 for u,v in zip(a,b))
    k=floor(q*count)
    indices={0,count,max(0,min(count,k)),max(0,min(count,k+1))}
    choices=[tuple(u+(v-u)*Q(i,count) for u,v in zip(a,b)) for i in indices]
    return count, min(choices,key=lambda v:(dist(v,p),v))


def rings(shape):
    assert shape.GetGeometryName()=='POLYGON'
    for i in range(shape.GetGeometryCount()):
        yield [vec(p[:2]) for p in shape.GetGeometryRef(i).GetPoints()[:-1]]


def evaluate(native, deck, mouth):
    raw=zlib.decompress(base64.b85decode(native['payload']))
    assert len(raw)==native['bytes'] and hashlib.sha256(raw).hexdigest()==native['sha256']
    old=union([from_xyz([v['xyz'] for v in t['v']]) for k in ('SouthTie','SouthKerb') for t in deck['triangles'][k]])
    new=union([from_xyz(t) for t in mouth['candidate_faces']])
    cut=new.Difference(old)
    cut_edges=[part for r in rings(cut) for part in segments(r)]
    source={}
    for f in json.loads(raw)['baseline_macro_native_faces']:
        for a,b in segments([vec(p) for p in from_xyz(f['xyz'])]):
            source.setdefault(tuple(sorted((a,b))),set()).add(f['native_face_index'])
    rows=[]
    for edge, owners in sorted(source.items()):
        for c,d in cut_edges:
            p=precise_x(*edge,c,d)
            if p is None:continue
            count,anchor=pins(*edge,p)
            s,u=su(p);sa,ua=su(anchor)
            segment_in_old_replacement=old.Boundary().Distance(line([list(map(float,c)),list(map(float,d))]))==0.
            rows.append(dict(indices=sorted(owners),original_edge_xz=[list(map(float,q)) for q in edge],old_edge_steps=count,
                intersection_xz=list(map(float,p)),intersection_su=[s,u],nearest_pin_xz=list(map(float,anchor)),nearest_pin_su=[sa,ua],
                distance_m=dist(p,anchor),inward_u_m=ua-u,s_move_m=sa-s,cut_segment_near_exact_toe=segment_in_old_replacement))
    outer=[r for r in rows if r['intersection_su'][1]<-4.49]
    return dict(scope='LITERAL_F32_LATTICE_TOPOLOGY_SCREEN_NO_GEOMETRY_CHANGED',
      strict_intersections=len(rows),closest_outer_alternatives=outer,rows=rows)


if __name__=='__main__':
    a=argparse.ArgumentParser(description=__doc__)
    for k in ('native','deck','mouth'): a.add_argument(k,type=Path)
    q=a.parse_args()
    print(json.dumps(evaluate(*(json.loads(getattr(q,k).read_text()) for k in ('native','deck','mouth'))),indent=2))
