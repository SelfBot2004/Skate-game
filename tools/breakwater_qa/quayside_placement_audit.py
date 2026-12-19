"""Audit native South Basin dressing solids against plan reserves and one another."""
import argparse
import json
from pathlib import Path
from n08_gap_screen import ADVISORY, get, polygon, site, line


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("log",type=Path)
    a=p.parse_args()
    prefix="SOUTH_QUAY_GATE "
    records=[json.loads(x[len(prefix):]) for x in a.log.read_text().splitlines() if x.startswith(prefix)]
    if len(records)!=1 or records[0]["errors"]:
        raise ValueError(f"Native dressing gate failed: {records[0]['errors'] if records else 'missing'}")
    native=records[0]
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    land = polygon(plan["land_polygon"])
    stop = {}
    ignore = {"props","lighting","signage"} # Only physical occupied ground reservations; optional furniture anchors are not corridors.
    for item in plan["items"]:
        if item["layer"] in ADVISORY or item["layer"] in ignore:
            continue
        g=site(item)
        if g is not None and not g.IsEmpty():
            stop[item["id"]]=g if g.IsValid() else g.MakeValid()
    for item in overlay["ground_stunt_assembly_register"]:
        stop[item["id"]+"-actual"]=polygon(item["envelope_polygon_xz"])
        stop[item["id"]+"-access"]=line(item["access_link_xz"]).Buffer(.29,24)
    for r in traffic["physical_crossing_candidates"]:
        for i,seg in enumerate(r["ends"]):
            stop[r["id"]+f":{i}"]=line(seg).Buffer(.5,24)
    solids={x["name"]:polygon(x["ring"]) for x in native.pop("solid_footprints")}
    if len(solids)!=native["solids"]: raise ValueError("Duplicate solid path")
    roadwalk = polygon([(67.,291.),(90.,291.),(90.,292.2),(67.,292.2)])
    results={}
    for k,g in solids.items():
        if g.Difference(land).GetArea()>1e-7:
            raise ValueError(f"Off-land solid {k}")
        if g.Intersects(roadwalk):
            raise ValueError(f"Occupied waterfront footway by {k}")
        d,id=min((g.Distance(v),n) for n,v in stop.items())
        if d<.4:
            raise ValueError(f"Insufficient reserve distance on solid {k}: {id} at {d:.3f}m")
        results[k]={"nearest_reserve":id,"clearance_m":round(d,5),
                    "quay_footway_clearance_m":round(g.Distance(roadwalk),5)}
    for i,(k,g) in enumerate(solids.items()):
        for h,b in list(solids.items())[i+1:]:
            if k.startswith("CraneRailSeat") and h.startswith("CraneFoot"):
                if k.split("/")[0][-1]==h[-1]:continue  # same physical crane connection
            if g.Intersection(b).GetArea()>1e-7:
                raise ValueError(f"Plan collision overlaps: {k}, {h}")
    print(json.dumps({"native":native,"plan_tested_reserves":len(stop),"solids":results,
        "limits":"Visual wall and rescue ladder do not alter macro terrain or water collision. No asset lane was mounted in the public default scene."},indent=2))


if __name__=="__main__":
    main()
