"""Independently check projected source lamps against real preview road cuts and plan reservations."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from n08_gap_screen import get, polygon
from next_road_spans import ADVISORY, line, point, site


def check(engine_path, source_path):
    prefix="WAREHOUSE_WALL_LIGHTS "
    records=[json.loads(x[len(prefix):]) for x in engine_path.read_text().splitlines() if x.startswith(prefix)]
    if len(records)!=1 or len(records[0]["assets"])!=8:
        raise ValueError(f"Expected eight native fixture records, got {records}")
    engine=records[0]
    source=json.loads(source_path.read_text())
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    master=get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
    reservations={}
    for item in master:
        if item["layer"] in ADVISORY:
            continue
        shape=site(item)
        if shape is not None and not shape.IsEmpty():
            reservations[item["id"]]=shape if shape.IsValid() else shape.MakeValid()
    for row in traffic["junctions"]:
        reservations[row["id"]]=point(row["point_xz"]).Buffer(8,24)
    for row in traffic["physical_crossing_candidates"]:
        for i, seg in enumerate(row["ends"]):
            reservations[f'{row["id"]}:{i+1}']=line(seg).Buffer(6,24)
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    for row in overlay["ground_stunt_assembly_register"]:
        reservations[row["id"]+"-built"]=polygon(row["envelope_polygon_xz"])
        reservations[row["id"]+"-access"]=line(row["access_link_xz"]).Buffer(.29)
    if len(source["native_cuts"])<3 or len(source["caps"])<6:
        raise ValueError("Actual native road/terminal footprint evidence missing")
    for name, polys in source["native_cuts"].items():
        reservations["native"+name]=union(polys)
    for name, poly in source["caps"].items():
        reservations["native:"+name]=polygon(poly)
    assets=[]
    for x in engine["assets"]:
        a,b,c,d=x["model_bounds"]
        silhouette=polygon([(a,b),(c,b),(c,d),(a,d)])
        walls=reservations[x["host"]]
        near=sorted((silhouette.Distance(g),k) for k,g in reservations.items() if k!=x["host"])
        native=sorted((silhouette.Distance(g),k) for k,g in reservations.items() if k.startswith("native"))
        assert silhouette.Intersection(walls).GetArea()<.006
        assets.append(dict(id=x["id"],host=x["host"],plate_in_host_plan_mm2=round(silhouette.Intersection(walls).GetArea()*1e6,3),
                           nearest={k:round(d,6) for d,k in near[:4]},
                           nearest_native={k:round(d,6) for d,k in native[:3]},
                           minimum_other_reservation_m=round(near[0][0],6),
                           pass_layout=near[0][0]>=.40 and native[0][0]>=.40))
    return dict(status="OPT_IN_ILLUSTRATIVE_LIGHT_FITTINGS_NO_ROUTE_OR_POWER_CHANGE",
                native=engine,footprints_checked=len(reservations)-1,
                recorded_road_owners=list(source["native_cuts"]),physical_hold_polygons=len(source["caps"]),
                laid_out_assets=assets,passes=not engine["failed"] and all(x["pass_layout"] for x in assets))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot_log",type=Path)
    parser.add_argument("native_footprints",type=Path)
    a=parser.parse_args()
    r=check(a.godot_log,a.native_footprints)
    print(json.dumps(r,indent=2))
    return 0 if r["passes"] else 1


if __name__=="__main__":
    raise SystemExit(main())
