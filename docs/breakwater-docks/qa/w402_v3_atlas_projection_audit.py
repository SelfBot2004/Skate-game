"""Exact projected XZ coverage of the native fan immediately before/after V3 loss."""
from fractions import Fraction
import json
import struct
import sys

from osgeo import ogr


def rational(n):
    return Fraction(struct.unpack("<f",struct.pack("<f",n))[0])


def determinant(a,b,c):
    return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])


def triangle(a,b,c):
    r=ogr.Geometry(ogr.wkbLinearRing)
    for x,z in (a,b,c,a):
        r.AddPoint_2D(float(x),float(z))
    face=ogr.Geometry(ogr.wkbPolygon)
    face.AddGeometry(r)
    return face


def locate(tri,p):
    a,b,c=tri
    signs=[determinant(a,b,p),determinant(b,c,p),determinant(c,a,p)]
    return all(s>=0 for s in signs) or all(s<=0 for s in signs)


def report(native):
    p=tuple(map(rational,native["witness"]))
    point=ogr.Geometry(ogr.wkbPoint)
    point.AddPoint_2D(*map(float,p))
    loss=native["captured_pre_east_cell"]["loss"]
    matches={}
    for phase in ("before","after"):
        faces=[]
        for index,poly in enumerate(loss[phase]):
            pts=[(rational(x),rational(z)) for x,_,z in poly]
            for i in range(1,len(pts)-1):
                tri=(pts[0],pts[i],pts[i+1])
                if determinant(*tri)==0:continue
                g=triangle(*tri)
                faces.append({"polygon":index,"fan":i,"covers":locate(tri,p),
                              "distance_m":g.Distance(point)})
        matches[phase]={"covering_fans":[r for r in faces if r["covers"]],
                        "nearest_projected_fan":min(faces,key=lambda r:r["distance_m"])}
    clip=tuple(tuple(map(rational,v)) for v in loss["cut_xz"])
    return {"signed_rational_crossings":[str(determinant(clip[i],clip[(i+1)%3],p)) for i in range(3)],
            "cutter_contains":locate(clip,p),"cutter_distance_m":triangle(*clip).Distance(point),**matches}


if __name__=="__main__":
    print(json.dumps(report(json.load(open(sys.argv[1],encoding="utf-8"))),separators=(",",":")))
