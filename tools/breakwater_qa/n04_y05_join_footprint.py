#!/usr/bin/env python3
"""Exact Godot-exported N04 s26–35 formation and protected route audit."""
import argparse
import json
from pathlib import Path
from road_followup_audit import reserve_geometry
from next_road_spans import line,footprint_checks
from j17_preflight import get
from e03_west_footprint import union

def build(path):
    data=json.loads(path.read_text())
    old,new,road=(union(data[k]) for k in ("previous_formation","formation","carriageway"))
    assert all(g.IsValid() and not g.IsEmpty() for g in (old,new,road))
    assert new.GetGeometryName()=="POLYGON",new.GetGeometryName()
    # Subtract only original installed cuts. A tiny 0.5mm tolerance absorbs
    # changes in how an existing edge's straight sections are triangulated.
    # The adjusted portion is also checked directly against Y05.
    fresh=new.Difference(old.Buffer(.0005,12))
    common,own,land=reserve_geometry()
    reserves=common|own["N04"]
    reserves.pop("N04")
    for rows in get("R7_3_Whole_Map_Corrections.json").values():
        if not isinstance(rows,list):continue
        for x in rows:
            if isinstance(x,dict) and x.get("id")=="VA-Y04":
                assert x["width"]==6
                reserves["VA-Y04"]=line(x["points"]).Buffer(3.,24)
    guard=[(k,g,g.GetEnvelope()) for k,g in reserves.items()]
    near=footprint_checks(fresh,guard,6.)
    # Unchanged old cut may already approach other reserves. This separate
    # whole-ribbon reading is included so it cannot pass as new clearance.
    nearest_all_y05=new.Distance(reserves["Y05"])
    assert near and near[0][0]>=.40,near[:10]
    assert nearest_all_y05>=.40 and new.Distance(reserves["VA-Y04"])>=.40
    assert land.Contains(new)
    return dict(status="NATIVE_GENERATOR_FOOTPRINT_CLOSED_TRIAL_ONLY",new_nominal_hard_s_m=[26.,35.],
        candidate_new_hard_m=9.,whole_carriageway_m2=round(road.GetArea(),7),full_formation_m2=round(new.GetArea(),7),
        previous_formation_m2=round(old.GetArea(),7),delta_formation_positive_m2=round(fresh.GetArea(),7),
        tested_reserves=len(guard),new_footprint_nearest=[dict(id=k,clearance_m=round(d,6)) for d,k in near[:12]],
        whole_formation_to_Y05_m=round(nearest_all_y05,6),whole_formation_to_VA_Y04_m=round(new.Distance(reserves["VA-Y04"]),6),
        scope="Read-only Godot-emitted formation polygons. No controlled crossing opened; installed floor and physical guard evidence are separate.")
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("native",type=Path);a=p.parse_args();print(json.dumps(build(a.native),indent=2))
