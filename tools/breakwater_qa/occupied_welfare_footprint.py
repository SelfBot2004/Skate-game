"""Check placed Pack06 facade assemblies against independent route/reserve geometry."""
import argparse
import json
from pathlib import Path

from next_road_spans import ADVISORY, get, line, point, polygon, rect, site

TARGET = Path("docs/breakwater-docks/qa/occupied-welfare-assets.json")
CLEARANCE = .40


def analyze(native):
    if native["errors"] or len(native["assemblies"])!=7:
        raise ValueError(f"Native fixture did not accept every assembly: {native}")
    guards={}
    for q in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if q["layer"] in ADVISORY:
            continue
        obj=site(q)
        if obj is not None and not obj.IsEmpty():
            guards[q["id"]]=obj if obj.IsValid() else obj.MakeValid()
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    for q in traffic["junctions"]:
        guards[q["id"]]=point(q["point_xz"]).Buffer(8.,24)
    for q in traffic["physical_crossing_candidates"]:
        for i,seg in enumerate(q["ends"]):
            guards[f'{q["id"]}-{i+1}']=line(seg).Buffer(6.,24)
    for q in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        guards[q["id"]+"-actual"]=polygon(q["envelope_polygon_xz"])
        guards[q["id"]+"-access"]=line(q["access_link_xz"]).Buffer(.29,24)
    edges={}
    for k,v in native["assemblies"].items():
        mesh=rect(v["bounds_xz"])
        host=v["host"]
        if host not in {"B03","B04","B15"} or not mesh.Intersects(guards[host]):
            raise ValueError(f"{k}: no exact wall-plane host overlap")
        # Approved shallow backing plate may intersect only the exact host.
        nearest=sorted((mesh.Distance(obs),key) for key,obs in guards.items() if key!=host)
        if nearest[0][0]<CLEARANCE:
            raise ValueError(f"{k}: off-host reserve clearance {nearest[:4]}")
        edges[k]=dict(host=host,nearest={key:round(d,5) for d,key in nearest[:5]})
    return dict(status="OPT_IN_WELFARE_FACADES_NO_NEW_ACCESS",
                protected_footprints=len(guards),min_required_m=CLEARANCE,native=native,
                installed_footprints=edges,
                limits="Mounted equipment/plate bounds only, excluding only the exact host wall parcel. Native rays do not verify GPU lighting, A15 performance, safety compliance or live route access.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("log",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    prefix="OCCUPIED_WELFARE_QA "
    rows=[json.loads(r[len(prefix):]) for r in a.log.read_text().splitlines() if r.startswith(prefix)]
    if len(rows)!=1:
        raise SystemExit("Expected exactly one native fixture record")
    data=json.dumps(analyze(rows[0]),indent=2)+"\n"
    if a.verify and TARGET.read_text()!=data:
        raise SystemExit("Occupied welfare evidence changed")
    print(data,end="")


if __name__=="__main__":
    main()
