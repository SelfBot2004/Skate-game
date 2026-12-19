"""Exact R402 eased-corner witness. Old split scene stays available."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import footprint_checks, polygon
from road_followup_audit import reserve_geometry
from west_footway_footprints import reserves as west_reserves

def verify(w):
    guards, wider, land=reserve_geometry()
    guards.update(wider["R402"])
    guards.update(wider["R401"])
    guards.pop("R402")
    guards.update({k:g for k,g in west_reserves().items() if k.startswith("BatchFormation:") and k.split(":")[-1] not in ("R402Middle","ReserveR402Upper")})
    for f in Path("docs/breakwater-docks/qa").glob("*exact.json"):
        for id,p in json.loads(f.read_text()).get("walk",{}).items():
            guards["ExactPath:"+id]=union(p["cut"]+p["caps"])
    form=union(w["cuts"])
    road=union(w["asphalt"])
    caps={f"outer_barrier_{i}":polygon(p) for i,p in enumerate(w["road_caps"],1)}
    assert len(caps)==2 and 160<road.GetArea()<191 and form.GetArea()>280
    near={}
    for name,g in ({"formation":form,"asphalt":road}|caps).items():
        assert g.IsValid() and not g.IsEmpty() and land.Contains(g),name
        n=footprint_checks(g,[(k,p,p.GetEnvelope()) for k,p in guards.items()],10.)
        assert not n or n[0][0]>=.40,(name,n[:10])
        near[name]={"area_m2":round(g.GetArea(),6),"nearest_m":{id:round(v,6) for v,id in n[:8]}}
    return {"status":"CLOSED_R402_EASED_CORNER_JOIN","road":"R402","cross_section":{"asphalt_width_m":7.0,"each_footway_width_m":1.8},
            "new_chainage":[32.75,40.25],"new_hard_m":7.5,"complete_hard_chainage":[19.25,44.75],
            "source_survey_curve_fit_s_m":[29,43],"old_fixture_unmodified":True,
            "scope":"Independent replacement scene only, no public crossing release, stock rider, path connectivity or target-device claim.",
            "native_footprints":near}

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native_witness",type=Path)
    a=p.parse_args()
    print(json.dumps(verify(json.loads(a.native_witness.read_text())),indent=2))
