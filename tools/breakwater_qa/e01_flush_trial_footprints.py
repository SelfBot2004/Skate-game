"""Exact capped E01 flush-edge provenance screen; no traffic/opening inference."""
import argparse
from pathlib import Path
import json

from e03_west_footprint import union
from east_link_reservations import guards
from next_road_spans import footprint_checks, get, polygon, rect


def load(path):
    return json.loads(path.read_text())


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("candidate",type=Path,help="E01_FLUSH_FOOTPRINT Godot export")
    p.add_argument("pass4",type=Path,help="prior exact Pass4 road/cap/prop native export")
    p.add_argument("prior_east",type=Path,help="prior east-followup direct Godot export")
    p.add_argument("prior_e02_join",type=Path,help="exact earlier E02 WST15 join native export")
    a=p.parse_args()
    native=load(a.candidate)
    prior=load(a.pass4)
    previous=load(a.prior_east)
    opt_in=load(a.prior_e02_join)
    if len(native["caps"])!=2 or len(native["prior_batch_cut"])<1500:
        raise ValueError("Full retained batch cut and exact physical terminal witnesses are required")
    spatial=guards("E01",get("R7_2_Traffic_and_Detail_Register.json"))
    spatial.update({"pass4:cut:"+k:union(v) for k,v in prior["native_cuts"].items()})
    spatial.update({"pass4:cap:"+k:polygon(v) for k,v in prior["caps"].items()})
    spatial.update({"pass4:asset:"+k:rect(v) for k,v in prior["prop_aabb_xz"].items()})
    spatial.update({"prior-cap:"+k:polygon(v) for k,v in previous["prior_batch"]["caps"].items()})
    for row in previous["candidate"].values():
        for j, shape in enumerate(row["caps"]):
            spatial["prior-east-cap:"+str(row["hard_s_m"])+":"+str(j)] = polygon(shape)
    spatial["prior:current-all-native-cuts"] = union(native["prior_batch_cut"])
    spatial["prior:E02-join-cut"] = union(opt_in["formation"])
    spatial["prior:E02-join-caps"] = union(opt_in["caps"])
    checks={}
    for name,key in [("actual_formation","cut"),("actual_caps","caps")]:
        subject=union(native[key])
        if not subject.IsValid() or subject.IsEmpty():
            raise ValueError(name+" invalid native polygon")
        matches=footprint_checks(subject,[(k,g,g.GetEnvelope()) for k,g in spatial.items()],15.)
        checks[name]={"min_clearance_m":round(matches[0][0],6),
                      "nearest_m":{k:round(d,6) for d,k in matches[:8]},
                      "area_m2":round(subject.GetArea(),6)}
    out={"scope":"closed native feasibility only","station_hard_m":[68.5,87.75],"hard_length_m":19.25,
         "station_formation_m":[67.25,89.0],"asphalt_width_m":7.3,"native_grade_edge_width_m":.13,
         "features_screened":len(spatial),"prior_batch_native_cut_count":len(native["prior_batch_cut"]),
         "minimum_allowable_clearance_m":.4,"checks":checks,
         "passes":all(v["min_clearance_m"]>=.4 for v in checks.values())}
    print(json.dumps(out,indent=2))
    return 0 if out["passes"] else 1


if __name__=="__main__":
    raise SystemExit(main())
