"""Screen nonuniform N04 perimeter locks; never modify held native geometry."""
import json
import math

from osgeo import ogr
from j17_preflight import polygon
from j19_surface_export import union
from n04_va_y04_mounted_cut_bound import area, tri_faces, xz
from n04_va_y04_s81_relocated_rim import QA, FEATHER, MACRO, LIMIT


def geometry(kind, points):
    g = ogr.Geometry(kind)
    for p in points:
        g.AddPoint_2D(*p)
    return g


def points(g):
    if g.IsEmpty():
        return
    if g.GetGeometryName() == "POINT":
        yield g.GetPoint_2D()
    elif g.GetGeometryName() == "LINESTRING":
        yield from (g.GetPoint_2D(i) for i in range(g.GetPointCount()))
    else:
        for i in range(g.GetGeometryCount()):
            yield from points(g.GetGeometryRef(i))


def height(face, p):
    a,b,c = face
    dx,dz=b[0]-a[0],b[2]-a[2]
    ex,ez=c[0]-a[0],c[2]-a[2]
    x,z=p[0]-a[0],p[1]-a[2]
    det=dx*ez-dz*ex
    return a[1]+((x*ez-z*ex)*(b[1]-a[1])+(dx*z-dz*x)*(c[1]-a[1]))/det


def segments(ring, source):
    for a,b in zip(ring,ring[1:]):
        line=geometry(ogr.wkbLineString,[a,b])
        length=math.dist(a,b)
        if length<1e-9:
            continue
        dx,dz=(b[0]-a[0])/length,(b[1]-a[1])/length
        at=lambda d:(a[0]+d*dx,a[1]+d*dz)
        projection=lambda p:max(0.,min(length,(p[0]-a[0])*dx+(p[1]-a[1])*dz))
        relevant=[(k,i,f,g) for k,i,f,g in source if g.Distance(line)<1e-8]
        distances=sorted({0.,length,*[projection(v) for _,_,_,g in relevant
                                      for v in points(g.Boundary().Intersection(line))]})
        for lo,hi in zip(distances,distances[1:]):
            if hi-lo<1e-8:
                continue
            mid=at((lo+hi)/2)
            pt=geometry(ogr.wkbPoint,[mid])
            covers=[(k,i,f) for k,i,f,g in relevant if g.Distance(pt)<1e-8]
            if not covers:
                yield dict(start=at(lo),end=at(hi),length_m=hi-lo,owner=None)
                continue
            # A retained hard edge always anchors the weld. Else hold the
            # exposed feather above the macro fallback as in the old rim.
            k,i,f=max(covers,key=lambda v:(v[0] not in (FEATHER,MACRO),v[0]==FEATHER,height(v[2],mid)))
            p,q=at(lo),at(hi)
            yl,yh=height(f,p),height(f,q)
            yield dict(start=p,end=q,length_m=hi-lo,owner=k,face=i,
                       height_m=[yl,yh],slope_percent=100*abs(yh-yl)/(hi-lo))


def run():
    export=json.loads((QA/"n04-va-y04-s81-source-faces-native.json").read_text())
    assert not export["failures"] and (export["locked_gate_native_hits"],export["original_held_panel_native_hits"])==(10,12)
    native=export["native_triangles"]
    hard=union(g for k,f in native.items() if k not in (FEATHER,MACRO) and (g:=tri_faces(f)))
    available=union(tri_faces(native[k]) for k in (FEATHER,MACRO))
    window=polygon([(-80.95,220.9),(-79.25,220.9),(-79.25,222.65),(-80.95,222.65)])
    previous=json.loads((QA/"n04-va-y04-s81-relocated-rim.json").read_text())
    source=[(k,i,f,g) for k,fs in native.items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    out=[]
    for t in previous["trials"]:
        broad=ogr.CreateGeometryFromJson(json.dumps(dict(type="Polygon",coordinates=t["outline"])))
        clipped=broad.Difference(hard).Intersection(window)
        assert clipped.IsValid() and clipped.GetGeometryName()=="POLYGON" and clipped.GetGeometryCount()==1
        boundary=clipped.GetBoundary()
        ss=list(segments(list(points(boundary)),source)) if boundary.GetGeometryName()=="LINESTRING" else []
        out.append(dict(margin_m=t["margin_m"],area_m2=area(clipped),
                        protected_hard_overlap_m2=area(clipped.Intersection(hard)),
                        unsupported_area_m2=area(clipped.Difference(available)),
                        touches_export_boundary=clipped.Distance(window.Boundary())<1e-8,
                        hard_segments=[s for s in ss if s["owner"] not in (FEATHER,MACRO,None)],
                        over_limit=[s for s in ss if s.get("slope_percent",0)>LIMIT],
                        unresolved_m=sum(s["length_m"] for s in ss if s["owner"] is None),
                        checked_segments=len(ss),eligible=False))
    return dict(scope="OFFLINE_NONUNIFORM_RIM_NECESSARY_CONDITIONS_ONLY",grade_limit_percent=LIMIT,holds=[10,12],credit_m=0,trials=out)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
