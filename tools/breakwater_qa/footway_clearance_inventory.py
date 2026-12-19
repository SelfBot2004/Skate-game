#!/usr/bin/env python3
"""Inventory planned pedestrian paths and their simultaneous-use dependencies.

Intersection is a coordination task, not proof of collision or a rejection of
a shared path. Treat each authored object by its own physical survey width.
"""
import argparse
from collections import Counter
import json
from pathlib import Path

from j17_preflight import get, line
from junction_crossing_dependencies import geometry
from next_road_spans import site

REPORT = Path("docs/breakwater-docks/qa/footway-clearance-inventory.json")
EPS_AREA = .0001
GUARD_LAYERS = {"roads", "buildings", "stunt_envelopes", "skate_routes",
                "lighting", "drainage", "parking_access", "rail"}

def valid(g):
    if g is None or g.IsEmpty():
        return None
    return g if g.IsValid() else g.MakeValid()

def physical(row):
    if row["kind"] == "line" and row.get("width"):
        return valid(line(row["points"]).Buffer(row["width"]*.5, 16))
    return valid(site(row))

def overlap(a, b):
    if not a.Intersects(b):
        return 0.
    i = a.Intersection(b)
    return i.GetArea() if i.GetDimension() == 2 else 0.

def inventory(data, traffic):
    physical_holds = [(key, "hold", g) for key, (_, _, g) in geometry(traffic).items()]
    rows = [r for r in data["items"] if r["layer"] == "paths" and
            r["kind"] == "line" and r.get("width", 0)>0]
    candidates = rows + [r for r in data["items"] if r["layer"] in GUARD_LAYERS]
    guards = [(r["id"], r["layer"], physical(r)) for r in candidates]
    result = []
    for row in sorted(rows, key=lambda r:r["id"]):
        shape = physical(row)
        demand = []
        for key, layer, g in guards + physical_holds:
            if key == row["id"] or g is None:
                continue
            hit = overlap(shape, g)
            if hit > EPS_AREA:
                demand.append({"id":key,"kind":layer,"overlap_m2":round(hit,4)})
        demand.sort(key=lambda r:(r["kind"], -r["overlap_m2"], r["id"]))
        result.append({"id":row["id"],"label":row.get("name",row["id"]),
                       "status_in_plan":row.get("status"),
                       "survey_m":round(line(row["points"]).Length(),3),
                       "plan_width_m":row["width"],"intersections":demand})
    return {"scope":"Overlaps from authored plan only; not built or released metres. Intersecting pedestrian routes may intentionally share a floor. Path length can overlap.",
            "path_count":len(result),"hold_count":len(physical_holds),
            "total_survey_m_raw":round(sum(x["survey_m"] for x in result),3),
            "paths_with_dependencies":dict(sorted(Counter(k for x in result
                for k in set(y["kind"] for y in x["intersections"])).items())),
            "paths":result}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    actual=json.dumps(inventory(get("Breakwater_Docks_Masterplan_R7_1.json"),
                                get("R7_2_Traffic_and_Detail_Register.json")),indent=2)+"\n"
    if a.verify:
        if REPORT.read_text()!=actual: raise SystemExit("Footway inventory differs from authored plan")
    else: print(actual,end="")

if __name__=="__main__": main()
