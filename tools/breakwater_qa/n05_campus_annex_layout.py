"""Audit N05 campus annex asset bounds against native pavement and plan reserves."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from east_link_reservations import guards
from n08_gap_screen import get, polygon
from next_road_spans import point


def check(log,native_file):
    prefix="N05_CAMPUS_ANNEX "
    results=[json.loads(l[len(prefix):]) for l in log.read_text().splitlines() if l.startswith(prefix)]
    if len(results)!=1 or len(results[0]["models"])!=3:
        raise ValueError(f"Expected one three-placement trial: {results}")
    evidence=results[0]
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    plan=guards(evidence["route"],traffic)
    for j in traffic["junctions"]:
        if evidence["route"] in j["roads"]:
            plan[j["id"]]=point(j["point_xz"]).Buffer(8,24)
    n=json.loads(native_file.read_text())
    road=union(n["cut"])
    caps=union(n["caps"])
    if not road.IsValid() or not caps.IsValid() or len(n["caps"])!=2:
        raise ValueError("Actual terrain or closure footprint unavailable")
    plan.update(native_road=road,native_caps=caps)
    for name in ("n05-campus-furniture-native.json","n05-public-realm-native.json"):
        existing=json.loads((Path("docs/breakwater-docks/qa")/name).read_text())
        for item in existing["native"]["models"]:
            ax,az,bx,bz=item["bounds"]
            plan[item["id"]]=polygon([(ax,az),(bx,az),(bx,bz),(ax,bz)])
    assets=[]
    shapes={}
    for item in evidence["models"]:
        ax,az,bx,bz=item["bounds"]
        shape=polygon([(ax,az),(bx,az),(bx,bz),(ax,bz)])
        shapes[item["id"]]=shape
        near=sorted((shape.Distance(g),name) for name,g in plan.items())
        assets.append(dict(id=item["id"],pavement_clearance_m=round(shape.Distance(road),6),
                           caps_clearance_m=round(shape.Distance(caps),6),
                           nearest_m={k:round(d,6) for d,k in near[:5]},passes=near[0][0]>=.40))
    pairs=[a.Distance(b) for i,a in enumerate(shapes.values()) for b in list(shapes.values())[i+1:]]
    passed=(not evidence["failures"] and all(a["passes"] for a in assets) and min(pairs)>=.40)
    return dict(native=evidence,reserved_shapes=len(plan),worst_separation_within_group_m=round(min(pairs),6),
                geometry_policy="Conservative whole model AABBs projected to XZ against actual native cut and cap polygons.",
                layout=assets,passes=passed)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("log",type=Path)
    p.add_argument("native_footprint",type=Path)
    a=p.parse_args()
    r=check(a.log,a.native_footprint)
    print(json.dumps(r,indent=2))
    return 0 if r["passes"] else 1


if __name__=="__main__":
    raise SystemExit(main())
