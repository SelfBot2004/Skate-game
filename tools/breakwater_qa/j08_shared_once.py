"""Audit one projected J08 owner union before float32, keeping literal coupons."""
import json,sys
from fractions import Fraction
from itertools import combinations
from pathlib import Path
from j08_macro_source_cut import area, f32, flatten, ogr, poly
from j08_lattice_remainder import polygons, union
from n05_b03_single_face import cdt_wkb

def exact_turns(bad, source, request):
    def sub(a,b): return tuple(x-y for x,y in zip(a,b))
    def cross(a,b): return a[0]*b[1]-a[1]*b[0]
    edges={}
    groups=[("old",[(f["source_triangle"],flatten(f["world"])) for f in source]),
            ("cut",list(enumerate(request["downstream_cut_quads"])))]
    for owner, rows in groups:
        for i,t in rows:
            for j,(a,b) in enumerate(zip(t,t[1:]+t[:1])):
                key=tuple(sorted(tuple(map(Fraction,v)) for v in (a,b)))
                edges.setdefault(key,[]).append([owner,i,j])
    for first,second in combinations(edges,2):
        a,b=first; s,t=second
        d,e=sub(b,a),sub(t,s)
        den=cross(d,e)
        if not den: continue
        u=cross(sub(s,a),e)/den
        w=cross(sub(s,a),d)/den
        if not (0<u<1 and 0<w<1):continue
        vertex=tuple(x+u*y for x,y in zip(a,d))
        for hit in bad:
            # Correlate the GEOS double output; nonrepresentability comes
            # from the exact rational, never from this display association.
            if max(abs(float(x)-y) for x,y in zip(vertex,hit["xz"]))>=1e-9:continue
            dyadic=[(x.denominator & (x.denominator-1))==0 for x in vertex]
            hit.setdefault("rational_edge_witnesses",[]).append(
                {"edges":[edges[first],edges[second]],"xz_fraction":list(map(str,vertex)),
                 "xz_dyadic":dyadic})
    return bad


def main(q):
    read=lambda n:json.loads((q/f'j08-native-{n}.json').read_text())
    source=read('macro-source')['faces']
    request=read('macro-request')
    pins=read('exact-lattice-selection')['faces']
    floors=[poly(flatten(f['world'])) for f in source]
    original=union(floors)
    cutter=union(poly(quad) for quad in request['downstream_cut_quads'])
    desired=original.Difference(cutter)
    coupons=[poly(flatten(p)) for p in pins]
    bound=union(coupons)
    assert area(bound.Difference(desired))==0
    surrounding=desired.Difference(bound)
    triangles=[]
    for g in polygons(surrounding):
        for t in polygons(cdt_wkb(g)):
            vertices=t.GetGeometryRef(0).GetPoints()[:-1]
            assert len(vertices)==3
            triangles.append(vertices)
    nominal=union(coupons+[poly(t) for t in triangles])
    rounded=[poly([(f32(x),f32(z)) for x,z in t]) for t in triangles]
    actual=union(coupons+[g for g in rounded if area(g)])
    bad=[]
    for g in polygons(desired):
        for k in range(g.GetGeometryCount()):
            ring=g.GetGeometryRef(k).GetPoints()[:-1]
            for i,(x,z) in enumerate(ring):
                if (x,z)==(f32(x),f32(z)):continue
                a,b,c=[tuple(map(Fraction, v)) for v in (ring[i-1],ring[i],ring[(i+1)%len(ring)])]
                det=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
                if not det:continue
                p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(x,z)
                bad.append({'xz':[x,z],'cross_m2':float(det),'to_cutter_m':cutter.Boundary().Distance(p),
                            'round_shift_m':((f32(x)-x)**2+(f32(z)-z)**2)**.5})
    crosses=[]
    for t in triangles:
        g=poly(t)
        owners=[r['source_triangle'] for f,r in zip(floors,source) if area(g.Intersection(f))>0]
        if len(owners)>1: crosses.append(len(owners))
    return dict(scope='single offline window; no production or native approval', unchanged_coupons=len(pins),
      source_faces=len(floors), replacement_triangles=len(triangles), source_seam_crossing_triangles=len(crosses),
      most_source_planes_crossed=max(crosses,default=1), nominal_symdiff_m2=area(nominal.SymDifference(desired)),
      f32_holes_m2=area(desired.Difference(actual)), f32_excess_m2=area(actual.Difference(desired)),
      f32_cutter_overlap_m2=area(actual.Intersection(cutter)),
      f32_pair_overlap_m2=sum(area(a.Intersection(b)) for i,a in enumerate(coupons+rounded) if area(a) for b in (coupons+rounded)[i+1:] if area(b)),
      f32_degenerate_triangles=sum(not area(g) for g in rounded),
      non_f32_turns=exact_turns(bad, source, request),status='OFFLINE_REJECTED_IF_ANY_PROJECTED_DEFECT')
if __name__=='__main__':print(json.dumps(main(Path(sys.argv[1])),indent=2))
