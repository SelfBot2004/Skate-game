"""Reproduce independent lower/upper grade-screened rim lock searches."""
import json

from n04_va_y04_s81_hard_rim import geometry, ogr, points, segments
from n04_va_y04_s81_relocated_rim import LIMIT, MACRO, QA
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def search(source, hard, caps, hard_cs, macro_cs):
    results=[]
    for i in hard_cs:
        z=i*.01
        a=min(points(hard.Intersection(geometry(ogr.wkbLineString,[(-81.,z),(-79.25,z)]))))
        for j in macro_cs:
            b=(-80.65,j*.01)
            line=geometry(ogr.wkbLineString,[a,b])
            hit=line.Intersection(caps)
            if not hit.IsEmpty() and hit.Length()>1e-7:
                continue
            pp=list(segments([a,b],source))
            if not pp or any(not p["owner"] for p in pp) or pp[-1]["owner"]!=MACRO:
                continue
            peak=max(p["slope_percent"] for p in pp)
            jump=max((abs(u["height_m"][1]-v["height_m"][0]) for u,v in zip(pp,pp[1:])),default=0.)
            results.append(dict(hard=a,macro=b,grade_percent=peak,join_delta_m=jump,segments=pp))
    results.sort(key=lambda x:x["grade_percent"])
    return dict(eligible_positions=len(results),within_grade=sum(r["grade_percent"]<=LIMIT for r in results),
                best=results[0])


def run():
    capture=json.loads((QA/"n04-va-y04-s81-wider-source-native.json").read_text())
    assert not capture["failures"] and (capture["locked_gate_native_hits"],
           capture["original_held_panel_native_hits"])==(10,12)
    source=[(k,i,f,g) for k,fs in capture["native_triangles"].items() for i,f in enumerate(fs)
            if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,i,f,g in source if "Footway" in k)
    caps=union(g for k,i,f,g in source if "TieInCaps" in k)
    low=search(source,hard,caps,range(22050,22061),range(21998,22010))
    high=search(source,hard,caps,range(22265,22316,5),range(22265,22316,5))
    assert low["within_grade"]>0 and high["within_grade"]==0
    return dict(scope="CAP_AVOIDING_DIAGONAL_NECESSARY_GRADE_ONLY",limit_percent=LIMIT,
                credit_m=0,lower_z=low,upper_z=high)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
