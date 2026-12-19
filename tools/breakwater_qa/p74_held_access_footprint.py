"""Screen exact emitted R401 and P74 works closure against all non-host reserves."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import footprint_checks, polygon
from road_followup_audit import reserve_geometry
from west_footway_footprints import reserves as west_reserves

def verify(witness):
    base, wider, land = reserve_geometry()
    base.update(wider["R401"])
    base.pop("R401")
    # The imported western paths and the constructed road batch remain in the
    # screening inventory; the accepted neighboring hard surfaces stay closed.
    base.update({k: g for k,g in west_reserves().items() if k.startswith("BatchFormation:")})
    for p in Path("docs/breakwater-docks/qa").glob("*exact.json"):
        for id, rec in json.loads(p.read_text()).get("walk",{}).items():
            base["ExactPath:"+id] = union(rec["cut"] + rec["caps"])
    drive=base.pop("P74-D")
    asphalt=union(witness["asphalt"])
    panels={f"road_cap{i}":polygon(p) for i,p in enumerate(witness["road_caps"],1)}
    assert len(panels)==2 and len(witness["cuts"])>12
    forms={"formation":union(witness["cuts"]),"driveway_cap":polygon(witness["driveway_cap"])}|panels
    assert forms["driveway_cap"].Distance(asphalt)>=.36, forms["driveway_cap"].Distance(asphalt)
    assert forms["formation"].Intersection(drive).GetArea()>10
    assert forms["driveway_cap"].Intersects(drive)
    for p in panels.values():
        assert not p.Intersects(drive)
    near={}
    for k,g in forms.items():
        assert g.IsValid() and not g.IsEmpty() and land.Contains(g),k
        d=footprint_checks(g,[(id,p,p.GetEnvelope()) for id,p in base.items()],6.)
        assert not d or d[0][0]>=.40,(k,d[:6])
        near[k]={"area_m2":round(g.GetArea(),6),"nearest_m":{id:round(dist,6) for dist,id in d[:8]}}
    return {"status":"CLOSED_R401_P74_SHARED_GRADE_THROAT","hard_s_m":[73.5,86.25],"new_hard_m":12.75,
        "asphalt_area_m2":round(asphalt.GetArea(),6),"asphalt_width_m":7.3,
        "authorized_shared_interface":"P74-D only; court reserve and all other assets unchanged",
        "throat_formed_in_reserve_m2":round(forms["formation"].Intersection(drive).GetArea(),6),
        "side_gate_clear_to_asphalt_m":round(forms["driveway_cap"].Distance(asphalt),6),
        "native_footprints":near}

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native_export",type=Path)
    a=p.parse_args()
    print(json.dumps(verify(json.loads(a.native_export.read_text())),indent=2))
