"""Grade-screen routed upper locks against the captured native surface."""
import json
import math

from n04_va_y04_s81_hard_rim import geometry, height, ogr, points, segments
from n04_va_y04_s81_relocated_rim import FEATHER, LIMIT, MACRO, QA
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def length(g):
    kind=g.GetGeometryName()
    if kind=="LINESTRING":
        return g.Length()
    if kind in ("MULTILINESTRING","GEOMETRYCOLLECTION"):
        return sum(length(g.GetGeometryRef(i)) for i in range(g.GetGeometryCount()))
    return 0.


def run():
    cap_data=json.loads((QA/"n04-va-y04-s81-wider-source-native.json").read_text())
    assert not cap_data["failures"] and (cap_data["locked_gate_native_hits"],
           cap_data["original_held_panel_native_hits"])==(10,12)
    source=[(k,i,f,g) for k,fs in cap_data["native_triangles"].items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,i,f,g in source if "Footway" in k)
    caps=union(g for k,i,f,g in source if "TieInCaps" in k)
    support=union(g for k,i,f,g in source)
    z0,z1=222.65,223.15
    zs=[round(z0+.025*j,8) for j in range(21)]
    anchors=[min(points(hard.Intersection(geometry(ogr.wkbLineString,[(-81.,z),(-79.25,z)])))) for z in zs]
    layers=[anchors]+[[(x,z) for z in zs] for x in
                      (-79.62,-79.67,-79.72,-79.77,-79.82,-79.87,-79.92,-80.,-80.15,-80.35,-80.65)]
    locked=[]
    checks={"projected_pairs":0,"grade_edges":0,"protected_interference":0,"missing_source":0,
            "within_grade":0}

    def source_y(p):
        pt=geometry(ogr.wkbPoint,[p])
        hits=[(k,i,f) for k,i,f,g in source if g.Distance(pt)<1e-8]
        if not hits:
            return None
        k,i,f=max(hits,key=lambda v:(v[0] not in (FEATHER,MACRO),v[0]==FEATHER,height(v[2],p)))
        return height(f,p)

    best=[(0.,[a]) for a in anchors]
    records=[]
    for layer in layers[1:]:
        future=[]
        matrix={}
        for b in layer:
            by=source_y(b)
            options=[]
            for old_peak,chain in best:
                a=chain[-1]
                if b[0]>=a[0] or by is None:
                    continue
                checks["projected_pairs"]+=1
                edge=geometry(ogr.wkbLineString,[a,b])
                if length(edge.Intersection(hard))>1e-8 or not edge.Intersection(caps).IsEmpty():
                    checks["protected_interference"]+=1
                    continue
                if length(edge.Difference(support))>1e-8:
                    checks["missing_source"]+=1
                    continue
                pieces=list(segments([a,b],source))
                if not pieces or any(not p["owner"] for p in pieces):
                    checks["missing_source"]+=1
                    continue
                local=max(p["slope_percent"] for p in pieces)
                checks["grade_edges"]+=1
                if local<=LIMIT:
                    checks["within_grade"]+=1
                matrix[(a,b)]=local
                options.append((max(old_peak,local),chain+[b]))
            if options:
                future.append(min(options,key=lambda v:v[0]))
        best=future
        records.append(matrix)
        locked.append(dict(x=layer[0][0],reachable=len(best),
                           min_peak_percent=min((r[0] for r in best),default=None)))
    result=min(best,key=lambda v:v[0])
    routed=result[1]
    # A continuous 2D deck also requires low slopes between non-neighbour
    # boundary vertices when the straight chord lies strictly in its outline.
    # Record the profiles; do not call a low route sufficient.
    routed_parts=[p for a,b in zip(routed,routed[1:]) for p in segments([a,b],source)]
    steep=[p for p in routed_parts if p["slope_percent"]>LIMIT]
    monotone=[]
    for sign in [1,-1]:
        state={a:0. for a in anchors}
        for matrix in records:
            new={}
            for (a,b),v in matrix.items():
                if a in state and sign*(b[1]-a[1])>=0:
                    new[b]=min(new.get(b,math.inf),max(v,state[a]))
            state=new
        monotone.append(min(state.values(),default=None))
    lower_z=222.4
    lower=min(points(hard.Intersection(geometry(ogr.wkbLineString,[(-81.,lower_z),(-79.25,lower_z)]))))
    section=polygon(routed+[(-80.65,lower_z),lower])
    assert section.IsValid()
    safe=section.Buffer(1e-9)
    pins=[]
    for p in routed_parts:
        for i in range(5):
            t=i/4.
            q=tuple((1.-t)*a+t*b for a,b in zip(p["start"],p["end"]))
            y=(1.-t)*p["height_m"][0]+t*p["height_m"][1]
            pins.append((q,y))
    contradiction=None
    for i,(a,ay) in enumerate(pins):
        for b,by in pins[i+1:]:
            d=math.dist(a,b)
            if d<.001:
                continue
            peak=100*abs(ay-by)/d
            if (contradiction is None or peak>contradiction["grade_percent"]) and safe.Contains(
                  geometry(ogr.wkbLineString,[a,b])):
                contradiction=dict(a=a,b=b,ay=ay,by=by,grade_percent=peak,length_m=d)

    limit_faces=[]
    target=geometry(ogr.wkbLineString,[(-80.65,z1),(-79.25,z1)])
    for k,i,f,g in source:
        if k==FEATHER and length(g.Intersection(target))>1e-7:
            a=f[0]
            m=math.hypot(height(f,(a[0]+1,a[2]))-a[1],height(f,(a[0],a[2]+1))-a[1])
            limit_faces.append(dict(face=i,grade=100*m,last_z=max(v[2] for v in f)))
    return dict(scope="BOUNDED_UPPER_ROUTED_GRADE_SCREEN_NOT_WELD",limit_percent=LIMIT,credit_m=0,
                window_z=[z0,z1],routes=checks,layers=locked,best_peak_percent=result[0],
                best_waypoints=routed,best_steep_segments=steep,
                minimum_monotone_peaks_percent=monotone,
                best_route_2d_chord_witness=contradiction,
                footprint_hard_overlap_m2=area(section.Intersection(hard)),
                footprint_cap_overlap_m2=area(section.Intersection(caps)),
                window_edge_source_hazards=limit_faces)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
