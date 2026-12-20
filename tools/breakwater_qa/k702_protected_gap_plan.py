"""Plan-only witness for the enclosed 2.50m joint between original K702 leaves."""
import json
from pathlib import Path

from held_footway_candidate_sweep import build_guard_index
from next_road_spans import footprint_checks,get,polygon

QA=Path("docs/breakwater-docks/qa")


def box(x0,x1,half):
    return polygon([(x0,342-half),(x1,342-half),(x1,342+half),(x0,342+half)])


def screen():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    guards,land=build_guard_index(plan,traffic)
    for stem in ("k702-walk-exact","k701-walk-exact","k704-walk-exact","w401-staff-exact"):
        source=json.loads((QA/(stem+".json")).read_text())
        for name,record in source["walk"].items():
            footprint=None
            for row in record["cut"]+record["caps"]:
                p=polygon(row)
                footprint=p if footprint is None else footprint.Union(p)
            guards[f"old:{stem}:{name}"]=footprint
        for field in ("exact_prior_road_cuts","exact_prior_road_caps"):
            footprint=None
            for row in source[field]:
                p=polygon(row)
                footprint=p if footprint is None else footprint.Union(p)
            if footprint is not None: guards[f"old:{stem}:{field}"]=footprint
    guards.pop("K7-02")
    actual=box(-221.25,-218.75,1.91)
    allowance=box(-222.50,-217.50,2.00)
    assert actual.IsValid() and allowance.Contains(actual) and land.Contains(allowance)
    left=box(-248.75,-221.25,1.91)
    right=box(-218.75,-196.25,1.91)
    contacts=[actual.Intersection(old) for old in (left,right)]
    assert all(g.GetDimension()==1 and abs(g.Length()-3.82)<1e-9 for g in contacts)
    assert abs(actual.Union(left).Union(right).GetArea()-52.5*3.82)<1e-8
    checks=[(k,p,p.GetEnvelope()) for k,p in guards.items()]
    assert not footprint_checks(allowance,checks,.4)
    return dict(scope="closed projected footprint only; actual floor and all panels require native gate",
                checked_guards=len(checks),clear_deck_m=3.5,nominal_formation_m2=actual.GetArea(),
                gap_plan_chainage_m=[255.11301329180446,257.61301329180446],
                exact_xz=[[-221.25,342],[-218.75,342]],left_existing_m=27.5,right_existing_m=22.5,
                new_length_m=2.5,join_floor_chainage_m=52.5,old_boundary_lengths_m=[g.Length() for g in contacts],
                nearest_reservations=footprint_checks(allowance,checks,10.)[:10],
                named_crossing_clearance_m={k:allowance.Distance(guards[k]) for k in guards if k=="PC25" or k.startswith("PC25:")})


if __name__=="__main__": print(json.dumps(screen(),indent=2))
