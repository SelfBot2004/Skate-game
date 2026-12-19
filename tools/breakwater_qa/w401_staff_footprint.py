"""Audit exact W401 staff-only isolated footway, including native earlier geometry."""
import argparse
import json
from pathlib import Path
from e03_west_footprint import union
from next_road_spans import CLEAR,footprint_checks
from west_footway_footprints import reserves,WINDOWS as BASE

OUTPUT=Path("docs/breakwater-docks/qa/w401-staff-clearance.json")
ID="W401ProtectedStaffApproach"

def audit(source):
    actual=source["walk"]
    assert set(actual)==set(BASE)|{ID}
    prior=json.loads(OUTPUT.with_name("west-footway-native-footprints.json").read_text())["walk"]
    assert all(actual[k]==prior[k] for k in BASE)
    guarded=reserves()
    del guarded["W401"]
    for key in ("exact_prior_road_cuts","exact_prior_road_caps"):
        assert source[key],key
        guarded[key]=union(source[key])
    for k in BASE:
        guarded["Walk:"+k]=union(actual[k]["cut"]+actual[k]["caps"])
    indexed=[(k,g,g.GetEnvelope()) for k,g in guarded.items()]
    assert len(actual[ID]["caps"])==2
    checked={}
    for kind in ("cut","caps"):
        g=union(actual[ID][kind])
        assert g.IsValid() and not g.IsEmpty()
        near=footprint_checks(g,indexed,6.)
        assert near and near[0][0]>=CLEAR,(kind,near)
        checked[kind]={"m2":round(g.GetArea(),6),"nearest_m":{k:round(d,6) for d,k in near[:8]}}
    return dict(status="CLOSED_RAIL_STAFF_PATH_NO_ACTIVE_RAIL_OR_CROSSING",
                id=ID,route="W401",hard_s_m=[12.75,35.25],new_hard_m=22.5,
                clear_width_m=2.5,crossing_buffer_m=6.,junction_buffer_m=8.,previous_native_paths_unchanged=True,
                minimum_clearance_m=CLEAR,guards=len(guarded),exact=checked)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("exact",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    result=json.dumps(audit(json.loads(a.exact.read_text())),indent=2)+"\n"
    if a.verify and result!=OUTPUT.read_text():raise SystemExit("W401 staff path footprint differs")
    print(result,end="")
