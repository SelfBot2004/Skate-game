"""Check exact native east footway cut and cap polygons against retained reserves."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import ADVISORY, footprint_checks, get, line, point, polygon, rect, site

ROUTES = {
    "K304WestFootway": ("K3-04",57.75,91.25,3.50),
    "K304MiddleFootway": ("K3-04",103.,133.50,3.50),
    "K304EastFootway": ("K3-04",153.,162.75,3.50),
    "B20ProtectedFootway": ("W6-B20",6.,28.,2.00),
}


def load(path):
    return json.loads(path.read_text())


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("walk",type=Path,help="exact new Godot footway cut and cap export")
    parser.add_argument("base",type=Path,help="earlier Pass4 Godot cuts/caps/props export")
    parser.add_argument("flush",type=Path,help="current E01 flush and inherited exact roads export")
    parser.add_argument("east",type=Path,help="earlier east road follow-up caps export")
    parser.add_argument("optin",type=Path,help="earlier E02 WST15 exact cut and cap export")
    a=parser.parse_args()
    walk=load(a.walk)
    if set(walk)!=ROUTES.keys() or any(len(walk[k]["caps"]) != 2 for k in ROUTES):
        raise ValueError("Footway allowlist and exact panels do not match")
    master=get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    previous=load(a.base); flush=load(a.flush); extra=load(a.east); optin=load(a.optin)
    reservations={}
    for item in master["items"]:
        if item["layer"] in ADVISORY:continue
        geometry=site(item)
        if geometry is not None and not geometry.IsEmpty():
            reservations[item["id"]]=geometry if geometry.IsValid() else geometry.MakeValid()
    for item in traffic["junctions"]:
        reservations[item["id"]]=point(item["point_xz"]).Buffer(8,24)
    for item in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(item["ends"]):
            reservations[f'{item["id"]}:{i+1}']=line(ends).Buffer(6,24)
    for item in overlay["ground_stunt_assembly_register"]:
        reservations[item["id"]+"-actual"]=polygon(item["envelope_polygon_xz"])
        reservations[item["id"]+"-access"]=line(item["access_link_xz"]).Buffer(.29)
    reservations.update({f"native-cut:{k}":union(v) for k,v in previous["native_cuts"].items()})
    reservations.update({f"native-cap:{k}":polygon(v) for k,v in previous["caps"].items()})
    reservations.update({f"prop:{k}":rect(v) for k,v in previous["prop_aabb_xz"].items()})
    reservations.update({f"earlier-batch-cap:{k}":polygon(v) for k,v in extra["prior_batch"]["caps"].items()})
    reservations.update({f"followup-cap:{k}":union(v["caps"]) for k,v in extra["candidate"].items()})
    reservations.update({
        "native-road-batch-exact":union(flush["prior_batch_cut"]),
        "E01-flush-exact":union(flush["cut"]),"E01-flush-caps":union(flush["caps"]),
        "E02-join-exact":union(optin["formation"]),"E02-join-caps":union(optin["caps"]),
    })
    report={}
    for id, row in walk.items():
        own,start,end,width = ROUTES[id]
        footprints=dict(reservations)
        del footprints[own]  # This is the intended reserved pedestrian host.
        for other, source in walk.items():
            if other!=id: footprints[other]=union(source["cut"]+source["caps"])
        indexed=[(name,geo,geo.GetEnvelope()) for name,geo in footprints.items()]
        d={}; areas={}
        for key in ("cut","caps"):
            geometry=union(row[key])
            if geometry.IsEmpty() or not geometry.IsValid():
                raise ValueError(f"{id}: invalid {key} footprint")
            near=footprint_checks(geometry,indexed,4.)
            if not near:
                raise ValueError(f"{id}: no nearby independent witness")
            d[key]={name:round(distance,6) for distance,name in near[:6]}
            areas[key]=round(geometry.GetArea(),6)
        gap=min(min(summary.values()) for summary in d.values())
        report[id]={"route":own,"hard_s_m":[start,end],"clear_width_m":width,
                    "hard_walkway_m":end-start,"occupied_m2":areas,"nearest_m":d,
                    "reserves_checked":len(indexed),"min_clearance_m":gap,"pass":gap>=.4}
    result={"status":"OPT_IN_NATIVE_FOOTWAY_FOOTPRINT_ONLY_NO_HELD_ROUTE_OPENED",
            "length_m":sum(x["hard_walkway_m"] for x in report.values()),
            "spans":report,"passes":all(x["pass"] for x in report.values())}
    print(json.dumps(result,indent=2))
    return 0 if result["passes"] else 1


if __name__=="__main__":
    raise SystemExit(main())
