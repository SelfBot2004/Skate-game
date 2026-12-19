"""Survey-plan audit for staged Y41 rail platform props, no road openings."""
import argparse
import json
import math
from pathlib import Path

from next_road_spans import ADVISORY, get, line, polygon, rect, registered_buffers, site

LAYOUT = Path("examples/breakwater_r74/rail_platform_assets/PLACEMENT.json")
REPORT = Path("docs/breakwater-docks/qa/rail-platform-asset-clearance.json")
MARGIN = .40
ASSETS = {"A150": "pallet", "A162": "twistlock", "A157": "20ft container"}


def planned_footprint(row,spec):
    px,pz=row["xz"]
    sx,_,sz=spec["size_xyz"]
    t=math.radians(row["yaw_deg"])
    c,s=math.cos(t),math.sin(t)
    return polygon([(px+u*c+v*s,pz-u*s+v*c) for u,v in
                    [(-sx/2,-sz/2),(sx/2,-sz/2),(sx/2,sz/2),(-sx/2,sz/2)]])


def audit():
    cfg=json.loads(LAYOUT.read_text())
    p=get("Breakwater_Docks_Masterplan_R7_1.json")
    t=get("R7_2_Traffic_and_Detail_Register.json")
    o=get("R7_4_Integration_and_Stunt_Register.json")
    register={x["id"]:x["asset_type"] for x in get("Breakwater_Docks_R7_Asset_Register.json")["assets"]}
    if {key:register[key] for key in ASSETS}!=ASSETS:
        raise ValueError("Named freight assets no longer match asset register")
    spatial={}
    for x in p["items"]:
        if x["layer"] not in ADVISORY:
            g=site(x)
            if g is not None and not g.IsEmpty():
                spatial[x["id"]]=g if g.IsValid() else g.MakeValid()
    for g in registered_buffers(t).values():
        spatial.update(g)
    for x in o["ground_stunt_assembly_register"]:
        spatial[x["id"]+"-stunt"]=polygon(x["envelope_polygon_xz"])
        if len(x["access_link_xz"])>1:
            spatial[x["id"]+"-access"]=line(x["access_link_xz"]).Buffer(.30,16)
    yards={x["id"]:x["bounds"] for x in p["items"] if x["id"] in cfg["required_yards"]}
    if yards!=cfg["required_yards"]:
        raise ValueError("Surveyed host changed")
    result={}
    instance_count=0
    rail_front_clearance=float("inf")
    for row in cfg["placements"]:
        id,host=row["id"],row["host"]
        asset=cfg["types"][row["type"]]
        g=planned_footprint(row,asset)
        if not spatial[host].Buffer(-.35).Contains(g):
            raise ValueError(f"{id} escaped host protection")
        a,b,c,d=g.GetEnvelope()
        nearest=[]
        for name,res in spatial.items():
            if name==host:
                continue
            x,y,z,w=res.GetEnvelope()
            if x>b+15 or y<a-15 or z>d+15 or w<c-15:
                continue
            nearest.append((g.Distance(res),name))
        if not nearest:
            raise ValueError(f"{id} missing nearby protected references")
        dist,name=min(nearest)
        if dist<MARGIN:
            raise ValueError(f"{id} cannot clear {name}: {dist:.4f} m")
        keep=min(g.Distance(rect(box)) for box in cfg["kept_unoccupied"][host])
        if keep<.25:
            raise ValueError(f"{id} overlaps no-storage operating lane")
        rail_front_clearance=min(rail_front_clearance,g.Distance(spatial["RL02"]))
        instance_count+=row["count"]
        result[id]=dict(yard=host,asset_register=asset["register"],centre_xz_m=row["xz"],
                        model_instances=row["count"],nearest_protected_plan_id=name,
                        protected_clearance_m=round(dist,5),kept_lane_clearance_m=round(keep,5))
    return dict(status="FREIGHT_PROPS_ONLY_NO_TRAFFIC_SWEEP_OR_ACCESS_APPROVAL",
                group_count=len(result),model_instance_count=instance_count,
                minimum_to_mapped_RL02_footprint_m=round(rail_front_clearance,5),
                minimum_unrelated_reserve_clearance_m=min(x["protected_clearance_m"] for x in result.values()),
                minimum_kept_lane_clearance_m=min(x["kept_lane_clearance_m"] for x in result.values()),
                placements=result)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify",action="store_true")
    args=parser.parse_args()
    result=json.dumps(audit(),indent=2)+"\n"
    if args.verify and REPORT.read_text()!=result:
        raise SystemExit("Y41 rail platform layout evidence changed")
    print(result,end="")
