"""Screen the bounded nontravel edge, not a traversable grade or native weld."""
from fractions import Fraction
import json

from osgeo import ogr

from j16_p71d_literal_half_face import QA, area, guards, get, nominal_prefix, packed, polygon
from j16_p71d_positive_footway_emit import established
from j16_p71d_positive_partition import patch, point


def xz_point(x, z):
    p = ogr.Geometry(ogr.wkbPoint)
    p.AddPoint_2D(x,z)
    return p


def plane_height(x,z,triangle):
    (a,b,c),(d,e,f),(g,h,i) = triangle
    det = (d-a)*(i-c)-(g-a)*(f-c)
    return b+((x-a)*(i-c)-(z-c)*(g-a))/det*(e-b)+((d-a)*(z-c)-(f-c)*(x-a))/det*(h-b)


def screen():
    native = json.loads((QA/"j16-p71d-native-macro-capture.json").read_text())
    source = json.loads((QA/"j16-p71d-native-source-capture.json").read_text())
    assert native["old_cap_valid"]
    nominal = polygon([packed(p) for p in nominal_prefix(source).GetGeometryRef(0).GetPoints()][:-1])
    protection = guards("E04",get("R7_2_Traffic_and_Detail_Register.json"))
    original_cap = polygon(native["old_cap_footprint_xz"])
    faces = {r["id"]: list(map(tuple,r["world"])) for r in native["faces"]}
    a,b = sorted(set(faces[5632]) & set(faces[5633]))
    c = next(p for p in faces[5633] if p not in (a,b))
    h = tuple(float((Fraction(x)+Fraction(y))/2) for x,y in zip(a,b))
    ahc = polygon([(x,z) for x,_,z in (a,h,c)])
    missing = nominal.Intersection(ahc)
    p71 = protection["P71-D"]
    forbidden = p71.Buffer(.40,256)
    stations = [8+.05*i for i in range(141)]
    hard,toe = patch(stations,-3,3),patch(stations,3,3.16)
    gradient = []
    for si in range(230):
        s=8.5+.025*si
        for ui in range(73):
            u=3.16+.025*ui
            x,z=point(s,u)
            p=xz_point(x,z)
            if missing.Intersects(p):
                dy=abs(established(s,u)-plane_height(x,z,faces[5633]))
                ds=p.Distance(forbidden)
                gradient.append((dy/ds,dy,ds,s,u,[x,z]))
    worst = max(gradient)
    assert len(gradient)==3547 and worst[0]>.26
    trials = []
    for width in [.15,.16,.20,.25]:
        belt=missing.Buffer(width,64).Intersection(ahc)
        literal_anchors = [(belt.Distance(xz_point(v["xyz"][0],v["xyz"][2])),v["su"],v["xyz"])
                           for f in source["fade"]["faces"] for v in f["vertices"] if v["su"][0]>=14.25]
        datum = dict(width_m=width, area_m2=area(belt), added_allowance_m2=area(belt.Difference(missing)),
                     hard_overlap_m2=area(belt.Intersection(hard)), toe_overlap_m2=area(belt.Intersection(toe)),
                     hard_clearance_m=belt.Distance(hard), p71_d_clearance_m=belt.Distance(p71),
                     original_cap_clearance_m=belt.Distance(original_cap), closest_literal_anchor=min(literal_anchors))
        if width==.15:
            assert belt.Distance(p71)>=.40 and area(belt.Intersection(forbidden))==datum["hard_overlap_m2"]==0
            assert datum["closest_literal_anchor"][0]>.47 and area(belt.Intersection(original_cap))==0
        else:
            assert datum["hard_overlap_m2"]>0
        trials.append(datum)
    return dict(scope="projected nontravel curb design envelope only; zero route, credit or installed collision",
                original_native_face=5633, candidate_nominal_m2=area(missing),
                preexisting_40cm_buffer_conflict_m2=area(ahc.Intersection(forbidden)),
                sample_count=len(gradient), minimum_grade_if_unmodified_nearest_edge=dict(
                    ratio=worst[0],mismatch_m=worst[1],run_m=worst[2],station=worst[3],offset=worst[4],point_xz=worst[5]),
                maximum_sampled_mismatch_m=max(g[1] for g in gradient),width_trials=trials)


if __name__=="__main__":
    print(json.dumps(screen(),indent=2))
