#!/usr/bin/env python3
"""Emit the two proposed E05 meshes with one literal packed shared edge."""
import argparse
from collections import Counter
from itertools import pairwise
import json
from pathlib import Path
from struct import pack, unpack

from e05_pc18_approach_grade import make, grad, roadheight
from e05_pc18_grade_kernel import sections
from next_road_spans import polygon

QA=Path("docs/breakwater-docks/qa")


def p32(p):
    return unpack("<fff",pack("<fff",*p))


def project(p):
    return p[:2]


def xz_ring(a,b):
    return polygon([project(p) for p in a]+[project(p) for p in reversed(b)])


def oriented(t):
    a,b,c=t
    det=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    if det==0:
        raise ValueError("Degenerate packed face")
    return t if det>0 else (a,c,b)


def indices(ts):
    out=Counter()
    for a,b,c in ts:
        out.update(tuple(sorted(e)) for e in [(a,b),(b,c),(c,a)])
    return out


def build():
    tracks=json.loads((QA/"e05-pc18-approach-bounds.json").read_text())["sides"]["negative"]["tracks"]
    profiles=[make(t,.10) for t in tracks]
    apron_rows=[[p32(f(j*.01)) for j in range(159)] for f in profiles]
    apron_faces=[]
    for r,s in pairwise(apron_rows):
        for j in range(158):
            a,b,c,d=r[j],r[j+1],s[j],s[j+1]
            apron_faces.extend((oriented((a,b,c)),oriented((b,d,c))))

    def row(u):
        result=[]
        for s,x,y,z,vx,vz in sections():
            if not 41.5<=s<=47.:
                continue
            xx,zz=x+u*vx,z+u*vz
            result.append(p32((xx,zz,roadheight((xx,zz)))))
        return result

    shared=[r[0] for r in apron_rows]
    assert len(shared)==71 and all(b[0]>a[0] for a,b in pairwise(shared))
    inner,outer=row(-3.66),row(-5.46)
    assert len(inner)==222 and all(p[1]==shared[0][1] for p in outer+shared)
    lo,hi=shared[0][0],shared[-1][0]
    outer=[p for p in outer if p[0]<lo]+shared+[p for p in outer if p[0]>hi]
    sidewalk=[]
    i=j=0
    while i+1<len(inner) or j+1<len(outer):
        if j+1==len(outer) or (i+1<len(inner) and inner[i+1][0]<outer[j+1][0]):
            sidewalk.append(oriented((inner[i],inner[i+1],outer[j])))
            i+=1
        else:
            sidewalk.append(oriented((inner[i],outer[j+1],outer[j])))
            j+=1
    walk=xz_ring(inner,outer)
    rim=apron_rows[0]+[r[-1] for r in apron_rows[1:]]+apron_rows[-1][-2::-1]+[r[0] for r in apron_rows[-2:0:-1]]
    ramp=polygon([project(p) for p in rim])
    locked=tuple(tuple(sorted(seg)) for seg in pairwise(shared))
    old_edges,new_edges=indices(sidewalk),indices(apron_faces)
    assert len(sidewalk)==349 and len(apron_faces)==22120
    assert all(old_edges[e]==1 and new_edges[e]==1 for e in locked)
    assert walk.IsValid() and ramp.IsValid()
    overlap=walk.Intersection(ramp).GetArea()
    assert overlap==0. and walk.GetBoundary().Intersection(ramp.GetBoundary()).Length()==hi-lo
    acc=max(grad(*t)[0] for t in apron_faces)
    road=max(grad(*t)[0] for t in sidewalk)
    assert max(acc,road)<=.053
    report=dict(scope="PROPOSED_PACKED_TWO_SURFACE_SEAM_ONLY_NO_MACRO_OR_ROUTE_OPENING",
                apron_faces=len(apron_faces), sidewalk_faces=len(sidewalk), shared_edge_segments=len(locked),
                shared_xz_length_m=hi-lo, packed_shared_z_m=shared[0][1],
                positive_projected_overlap_m2=overlap, apron_max_grade_pct=acc*100., sidewalk_max_grade_pct=road*100.,
                sidewalk_min_triangle_m2=min(grad(*t)[3] for t in sidewalk))
    return report,(sidewalk,apron_faces,shared)


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--payload",type=Path)
    a=cli.parse_args()
    report,(walk,apron,shared)=build()
    print(json.dumps(report,indent=2))
    if a.payload:
        def xyz(p):return [p[0],p[2],p[1]]
        a.payload.write_text(json.dumps({"sidewalk":[[xyz(p) for p in t] for t in walk],
                                         "apron":[[xyz(p) for p in t] for t in apron],
                                         "shared_edge":[xyz(p) for p in shared]},separators=(",",":"))+"\n")


if __name__=="__main__":
    main()
