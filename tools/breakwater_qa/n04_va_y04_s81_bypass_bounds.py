"""Certify necessary endpoint grade bounds on a fixed native N04 lock."""
import json
import math

from n04_va_y04_s81_hard_rim import ogr, geometry, points, segments
from n04_va_y04_s81_relocated_rim import QA, FEATHER, MACRO, LIMIT
from n04_va_y04_mounted_cut_bound import area, polygon, tri_faces, union, xz


def at(segment, t):
    a,b=segment["start"],segment["end"]
    ya,yb=segment["height_m"]
    return (a[0]+t*(b[0]-a[0]), ya+t*(yb-ya), a[1]+t*(b[1]-a[1]))


def strongest(hard, outer, shape, lo, hi):
    """A sampled witness is sufficient to reject; an absence cannot pass."""
    best=None
    covered=shape.Buffer(1e-9)
    for h in hard:
        for s in outer:
            for i in range(17):
                a=at(h,i/16)
                for j in range(17):
                    b=at(s,j/16)
                    if not lo <= b[2] <= hi:
                        continue
                    distance=math.hypot(b[0]-a[0],b[2]-a[2])
                    if distance<.005:
                        continue
                    dy=abs(b[1]-a[1])
                    deficit=dy-distance*LIMIT/100
                    if (best is None or deficit>best["deficit_m"]) and covered.Contains(
                            geometry(ogr.wkbLineString,[(a[0],a[2]),(b[0],b[2])])):
                        best=dict(hard_xyz=a, outer_xyz=b, hard_face=h["face"],
                                  owner=s["owner"], outer_face=s["face"], plan_m=distance,
                                  rise_m=dy, grade_percent=100*dy/distance, deficit_m=deficit)
    return best


def run():
    export=json.loads((QA/"n04-va-y04-s81-source-faces-native.json").read_text())
    assert not export["failures"] and (export["locked_gate_native_hits"],
           export["original_held_panel_native_hits"])==(10,12)
    native=export["native_triangles"]
    source=[(k,i,f,g) for k,fs in native.items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,f in native.items() if k not in (FEATHER,MACRO)
               and (g:=tri_faces(f)))
    window=polygon([(-80.95,220.9),(-79.25,220.9),(-79.25,222.65),(-80.95,222.65)])
    trials=json.loads((QA/"n04-va-y04-s81-relocated-rim.json").read_text())["trials"]
    original=ogr.CreateGeometryFromJson(json.dumps(dict(type="Polygon",coordinates=trials[0]["outline"])))
    out=[]
    for label,faces in (("original",()),("north-8-11",(8,11)),("north-8-10-11",(8,10,11))):
        shape=original.Clone()
        for k,i,_,g in source:
            if k==FEATHER and i in faces:
                shape=shape.Union(g)
        shape=shape.Difference(hard).Intersection(window)
        ss=list(segments(list(points(shape.Boundary())),source))
        anchors=[s for s in ss if s['owner'] not in (None,MACRO,FEATHER)]
        for label2,lo,hi in (("south",220.90,221.50),("north",221.50,222.65)):
            tie=[s for s in ss if s["owner"] in (MACRO,FEATHER)
                 and min(s["start"][1],s["end"][1])<=hi and max(s["start"][1],s["end"][1])>=lo]
            w=strongest(anchors,tie,shape,lo,hi)
            out.append(dict(lock=label, half=label2, outer_pieces=len(tie), witness=w))
    return dict(scope="OFFLINE_FIXED_EDGE_ENDPOINT_WITNESSES_ONLY",holds=[10,12],
                grade_limit_percent=LIMIT, credit_m=0, rows=out)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
