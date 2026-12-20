"""Classify local representable bridge anchors for three real J08 edge turns."""
import json
import math
import sys
from fractions import Fraction as F
from pathlib import Path
from j08_macro_source_cut import area, f32, flatten, ogr, poly
from j08_lattice_remainder import union

def distance(a,b):
    return math.dist(tuple(map(float,a)),tuple(map(float,b)))

def sub(a,b):return tuple(x-y for x,y in zip(a,b))

def cross(a,b):return a[0]*b[1]-a[1]*b[0]

def edge(verts,i):
    return tuple(tuple(map(F,p)) for p in (verts[i],verts[(i+1)%len(verts)]))

def anchors(e,p):
    a,b=e
    g=math.gcd(*(int(h*(2**n)) for h,n in zip(sub(b,a),(17,15))))
    assert g>0 and all((h*(2**n)).denominator==1 for h,n in zip(sub(b,a),(17,15)))
    d=sub(b,a)
    alpha=next((v/s for v,s in zip(sub(p,a),d) if s),None)
    projected=alpha*g
    assert projected.denominator!=1 and 0<projected<g
    return [tuple(a0+F(i,g)*d0 for a0,d0 in zip(a,d)) for i in (math.floor(projected),math.ceil(projected))],g

def run(q):
    load=lambda k:json.loads((q/f'j08-native-{k}.json').read_text())
    old={r['source_triangle']:flatten(r['world']) for r in load('macro-source')['faces']}
    req=load('macro-request')
    cuts=req['downstream_cut_quads']
    witness=load('shared-owner-xz-rejection')['non_f32_turns']
    out=[]
    for w in witness:
        for e in w['rational_edge_witnesses']:
            keys=[next(iter(x)) for x in e['edges']]
            if sorted(k[0] for k in keys)!=['cut','old']:continue
            p=tuple(map(F,e['xz_fraction']))
            edge_anchors=[]
            for domain,i,j in keys:
                opts,count=anchors(edge((old if domain=='old' else cuts)[i],j),p)
                assert all(f32(float(coord))==coord for xy in opts for coord in xy)
                edge_anchors.append(dict(owner=domain,ordinal=i,edge=j,f32_intervals=count,
                     choices=[{'xz':list(map(float,k)),'distance_m':distance(p,k)} for k in opts]))
            out.append(dict(xz=w['xz'],nearest_anchors=edge_anchors))
    return out

if __name__=='__main__':print(json.dumps(run(Path(sys.argv[1])),indent=2))
