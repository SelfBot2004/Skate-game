"""Verify actual Godot cut and cap rings for the isolated 3m R401 join."""
import argparse
import json
from pathlib import Path
from road_completion_inventory import work_index
from road_followup_audit import reserve_geometry
from road_additive_batch import D, measure, sub
from next_road_spans import CLEAR, footprint_checks, polygon, rect
from e03_west_footprint import union
from j17_preflight import get

def verify(native,witness):
    source=json.loads(native.read_text())
    baseline=json.loads(witness.read_text())
    assert set(source)=={"formation","caps"} and len(source["formation"])>100 and len(source["caps"])==2
    assert len(baseline["native_cuts"])==7 and len(baseline["caps"])==34 and len(baseline["prop_aabb_xz"])==670
    old,_=work_index()
    fresh=sub([(255.75,318.75)],old["R401"]["all_prior"])
    assert fresh==[[D("268.25"),D("271.25")]] and measure(fresh)==D(3)
    plan,widened,land=reserve_geometry()
    base=plan|widened["R401"]
    base.pop("R401")
    native_props={k:rect(v) for k,v in baseline["prop_aabb_xz"].items()}
    prior_caps={k:polygon(v) for k,v in baseline["caps"].items()}
    native_roads={k:union(v) for k,v in baseline["native_cuts"].items()}
    actual=union(source["formation"])
    guards=base|native_props|prior_caps|native_roads
    guard_rows=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    near=footprint_checks(actual,guard_rows,4.)
    caps=[]
    for pts in source["caps"]:
        cap=polygon(pts)
        q=footprint_checks(cap,guard_rows,4.)
        caps.append(dict(near=[dict(id=k,clearance_m=round(d,6)) for d,k in q[:7]],
                         nearest_m=q[0][0] if q else None))
    clear=bool(near) and near[0][0]>=CLEAR and all(x["nearest_m"] is None or x["nearest_m"]>=CLEAR for x in caps)
    return dict(status="CLOSED_TRIAL_NATIVE_FOOTPRINT" if clear else "REJECTED_FOOTPRINT",guard_count=len(guards),
                measured_new_hard_m=3.0 if clear else 0.0,native_cut_m2=round(actual.GetArea(),6),
                native_polygon_quads=len(source["formation"]),road_near=[dict(id=k,clearance_m=round(d,6)) for d,k in near[:10]],
                cap_witnesses=caps,land_edge_m=round(actual.Distance(land.Boundary()),6),
                scope="Standalone join includes two earlier preview pieces, not J23/J25. No strict stock or public release implied.")

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native",type=Path)
    p.add_argument("pass4_witness",type=Path)
    a=p.parse_args()
    outcome=verify(a.native,a.pass4_witness)
    print(json.dumps(outcome,indent=2))
    raise SystemExit(0 if outcome["measured_new_hard_m"]==3. else 1)
