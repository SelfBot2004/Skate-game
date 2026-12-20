"""Held J16 literal macro rim feasibility; not a weld or fixture."""
import json
from fractions import Fraction
from itertools import pairwise
from math import dist,gcd
from pathlib import Path

from east_link_reservations import guards
from j16_p71d_grade_screen import a as origin,dx,dz
from j16_p71d_macro_owner_screen import area,f32,intersect,nominal_prefix,packed
from next_road_spans import get,polygon

SCALE=1<<20
TERMINAL_SEGMENT=141


def grid_nodes(hit,edge):
    a,b=edge
    A=tuple(round(x*SCALE) for x in a)
    B=tuple(round(x*SCALE) for x in b)
    assert all(q/SCALE==x for q,x in zip(A+B,a+b))
    D=tuple(v-u for u,v in zip(A,B))
    G=gcd(*D)
    step=tuple(d//G for d in D)
    axis=0 if step[0] else 1
    near=round((hit[axis]*SCALE-A[axis])/step[axis])
    ids=sorted({0,G,*range(max(0,near-64),min(G,near+64)+1)})
    valid=[]
    for i in ids:
        p=tuple((u+i*d)/SCALE for u,d in zip(A,step))
        if tuple(map(f32,p))==p:
            valid.append(p)
    return G,min(valid,key=lambda p:(dist(p,hit),p)),valid if G<=128 else None


def local(p):
    x,z=p[0]-origin[0],p[1]-origin[1]
    return x*dx+z*dz,-x*dz+z*dx


def run(macro,original):
    points=[packed(v) for v in nominal_prefix(original).GetGeometryRef(0).GetPoints()]
    terminal={packed((v['xyz'][0],v['xyz'][2])) for t in original['fade']['faces'] for v in t['vertices']
              if v['su'][0]==14.25 and v['su'][1] in [f32(4.96),f32(5.61)]}
    assert set(points[TERMINAL_SEGMENT:TERMINAL_SEGMENT+2])==terminal
    nominal=polygon(points[:-1])
    source=[(r['id'],[packed((x,z)) for x,y,z in r['world']]) for r in macro['faces']]
    source=[(k,ring) for k,ring in source if area(polygon(ring).Intersection(nominal))>0]
    hits={}
    for j,(c,d) in enumerate(pairwise(points)):
        for _,rim in source:
            for a,b in pairwise(rim+rim[:1]):
                hit=intersect(a,b,c,d)
                if hit is None or all(Fraction(f32(x))==x for x in hit):
                    continue
                hits.setdefault((j,hit),set()).add(tuple(sorted((a,b))))
    found=[]
    for (j,hit),edges in sorted(hits.items()):
        assert len(edges)==1
        e=next(iter(edges))
        span,snap,nodes=grid_nodes(hit,e)
        found.append(dict(segment=j,hit_xz=list(map(float,hit)),old_edge_xz=e,
            nearest_packed_xz=snap,shift_m=dist(snap,hit),source_edge_lattice_steps=span,
            candidate_road_frame=local(snap),original_road_frame=local(hit),
            feasible_edge_nodes_xz=nodes,frozen_terminal=j==TERMINAL_SEGMENT))
    assert len(found)==12
    protected=guards('E04',get('R7_2_Traffic_and_Detail_Register.json'))

    def trial(select):
        out=[]
        for j,(a,b) in enumerate(pairwise(points)):
            out.append(a)
            muts=[(dist(row['hit_xz'],a),row['nearest_packed_xz']) for row in found
                  if row['segment']==j and select(row)]
            out.extend(p for _,p in sorted(muts))
        cleaned=[out[0]]
        for p in out[1:]:
            if p!=cleaned[-1]:
                cleaned.append(p)
        shaped=polygon(cleaned)
        # Used for measuring the error of the rejected rings only.
        diagnostic=shaped if shaped.IsValid() else shaped.MakeValid()
        return dict(valid=bool(shaped.IsValid()),area_m2=shaped.GetArea(),
                    diagnostic_extra_m2=area(diagnostic.Difference(nominal)),
                    diagnostic_loss_m2=area(nominal.Difference(diagnostic)),
                    nearest_protected_m=sorted((diagnostic.Distance(g),k) for k,g in protected.items())[:3])

    def regular(x):
        return x['shift_m']<.001 and not x['frozen_terminal']
    return dict(scope='HELD_EXACT_EDGE_LATTICE_SCREEN_NO_RECONSTRUCTION',
        macro_faces=len(source),nonpacked_crossings=len(found),regular_pins=sum(regular(r) for r in found),
        remaining_blockers=[r for r in found if not regular(r)],
        regular_only=trial(regular),all_except_terminal=trial(lambda r:not r['frozen_terminal']),
        all_pins=trial(lambda r:True))


if __name__=='__main__':
    q=Path('docs/breakwater-docks/qa')
    print(json.dumps(run(json.loads((q/'j16-p71d-native-macro-capture.json').read_text()),
                         json.loads((q/'j16-p71d-native-source-capture.json').read_text())),indent=2))
