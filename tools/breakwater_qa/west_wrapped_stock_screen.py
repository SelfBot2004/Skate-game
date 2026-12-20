#!/usr/bin/env python3
"""Keep A151 wrapped stock out of original freight lanes and object footprints."""
import json
from pathlib import Path
import re

from next_road_spans import ADVISORY, get, line, polygon, rect, registered_buffers, site
from rail_platform_asset_clearance import planned_footprint

BASE=Path("examples/breakwater_r74")


def audit():
    source=(BASE/"west_wrapped_stock/west_wrapped_stock.gd").read_text()
    slots=re.findall(r'^\s*"([A-Za-z0-9]+)": \["(Y[0-9]+)", Vector2\(([-.0-9]+),([-.0-9]+)\)\],$',source,re.M)
    assert len(slots)==7 and len(set(r[0] for r in slots))==7
    sizes={"size_xyz":[1.22,1.32,.82]}
    spatial={}
    for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if r["layer"] not in ADVISORY and (g:=site(r)) is not None and not g.IsEmpty():
            spatial[r["id"]]=g if g.IsValid() else g.MakeValid()
    for r in registered_buffers(get("R7_2_Traffic_and_Detail_Register.json")).values():
        spatial.update(r)
    for r in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        spatial[r["id"]+"-stunt"]=polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"])>1:
            spatial[r["id"]+"-access"]=line(r["access_link_xz"]).Buffer(.30,16)
    locked={}
    for f in ("rail_platform_assets/PLACEMENT.json","custom_rail/placements.json",
              "western_freight_assets/PLACEMENT.json","custom_freight/PLACEMENT.json"):
        d=json.loads((BASE/f).read_text())
        for r in d["placements"]:
            k=r.get("host",d.get("host"))
            locked.setdefault(k,{})[r["id"]]=planned_footprint(r,d["types"][r["type"]])
        for k,rs in d.get("kept_unoccupied",{}).items():
            for j,box in enumerate(rs):
                locked.setdefault(k,{})[f"{f}:{j}"]=rect(box)
    pairs={}
    for k,host,x,z in slots:
        g=planned_footprint(dict(xz=[float(x),float(z)],yaw_deg=0),sizes)
        assert spatial[host].Buffer(-.35).Contains(g),(k,"host boundary")
        nearest=min((g.Distance(h),i) for i,h in spatial.items() if i!=host)
        old=min((g.Distance(h),i) for i,h in locked[host].items())
        assert min(nearest[0],old[0])>=.40,(k,nearest,old)
        assert all(g.Distance(r["shape"])>=.40 for r in pairs.values())
        pairs[k]=dict(shape=g,yard=host,nearest_register=nearest,nearest_existing_or_lane=old,checked_local=len(locked[host]))
    for r in pairs.values():del r["shape"]
    return dict(scope="GDAL protection screen with compact placement separately; no full inherited terrain approval",
                guarded_register_geometries=len(spatial),placements=pairs)


if __name__=="__main__":
    print(json.dumps(audit(),indent=2))
