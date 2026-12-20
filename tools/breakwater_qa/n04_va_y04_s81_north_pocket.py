"""Offline screen of a surgical N04 north pocket against original faces."""
import json

from n04_va_y04_s81_hard_rim import ogr, points, segments
from n04_va_y04_s81_relocated_rim import QA, FEATHER, MACRO, LIMIT
from n04_va_y04_mounted_cut_bound import area, polygon, tri_faces, union, xz


def run():
    export=json.loads((QA/"n04-va-y04-s81-source-faces-native.json").read_text())
    assert not export["failures"] and (export["locked_gate_native_hits"],
           export["original_held_panel_native_hits"])==(10,12)
    native=export["native_triangles"]
    source=[(k,i,f,g) for k,fs in native.items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,f in native.items() if k not in (FEATHER,MACRO)
               and (g:=tri_faces(f)))
    support=union(tri_faces(native[k]) for k in (FEATHER,MACRO))
    window=polygon([(-80.95,220.9),(-79.25,220.9),(-79.25,222.65),(-80.95,222.65)])
    trials=json.loads((QA/"n04-va-y04-s81-relocated-rim.json").read_text())["trials"]
    previous=next(t for t in trials if t["margin_m"]==.005)
    original=ogr.CreateGeometryFromJson(json.dumps(dict(type="Polygon",coordinates=previous["outline"])))
    baseline=original.Difference(hard).Intersection(window)
    out=[]
    for faces in ((8,11),(8,10,11)):
        target=union(g for k,i,_,g in source if k==FEATHER and i in faces)
        for margin in (0.,.002,.005,.015):
            proposed=original.Union(target.Buffer(margin) if margin else target)
            clipped=proposed.Difference(hard).Intersection(window)
            assert clipped.IsValid() and clipped.GetGeometryName()=="POLYGON" and clipped.GetGeometryCount()==1
            ss=list(segments(list(points(clipped.Boundary())),source))
            north=[s for s in ss if s["owner"]==FEATHER and min(s["start"][1],s["end"][1])>221.5
                   and s.get("slope_percent",0)>LIMIT]
            sout=[s for s in ss if s["owner"]==FEATHER and min(s["start"][1],s["end"][1])<=221.5
                  and s.get("slope_percent",0)>LIMIT]
            out.append(dict(target_faces=faces,margin_m=margin,added_area_m2=area(clipped.Difference(baseline)),
                            hard_overlap_m2=area(clipped.Intersection(hard)),missing_area_m2=area(clipped.Difference(support)),
                            north_overgrade_m=sum(s["length_m"] for s in north),
                            north_overgrade_faces=sorted({s["face"] for s in north}),
                            north_worst_grade_percent=max((s["slope_percent"] for s in north),default=0.),
                            target_faces_overgrade_m=sum(s["length_m"] for s in north if s["face"] in faces),
                            south_overgrade_m=sum(s["length_m"] for s in sout),
                            all_bad_north_segments=north,
                            touches_export_boundary=clipped.Distance(window.Boundary())<1e-8))
    return dict(scope="OFFLINE_NORTH_POCKET_SCREEN_NOT_NATIVE_OR_ROUTE_APPROVAL",
                grade_limit_percent=LIMIT,holds=[10,12],credit_m=0,trials=out)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
