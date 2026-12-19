"""Check the exact Godot dump from tests/n06_j14_approach_polygons.gd."""
import json
import sys
from pathlib import Path
from road_followup_audit import reserve_geometry
from next_road_spans import footprint_checks, get
from e03_west_footprint import union
s = json.loads(next(x.split(" ", 1)[1] for x in Path(sys.argv[1]).read_text().splitlines() if x.startswith("N06_PLAN_NATIVE ")))
assert not s["native_rejections"] and len(s["caps"]) == 2 and s["row_count"] > 0 and len(s["cut_rings"]) > 0
g = union(s["cut_rings"] + s["caps"])
common, registered, land = reserve_geometry()
reserves = common | registered["N06"]
reserves.pop("N06")
assert g.IsValid() and land.Contains(g)
dist = footprint_checks(g, [(k, v, v.GetEnvelope()) for k,v in reserves.items()], 8)
assert not dist or dist[0][0] > .40, dist[:10]
a,b=77.5,81.75
live = json.loads(Path("docs/breakwater-docks/qa/road-link-pass-progress.json").read_text())
assert any(lo <= a < b <= hi for lo,hi in next(r["unbuilt_intervals_s_m"] for r in live["remaining_by_road"] if r["road"]=="N06"))
sections = next(r["sections"] for r in get("R7_2_Traffic_and_Detail_Register.json")["roads"] if r["road"]=="N06")
assert not any(max(a,q["from_m"]) < min(b,q["to_m"]) for q in sections if q["type"]=="hold")
print(json.dumps(dict(new_s_m=[a,b], new_m=b-a, combined_hard_s_m=[a,90.25], formation_s_m=[76.25,91.5],
    exact_accepted_road_rows=s["row_count"], cut_cells=len(s["cut_rings"]), caps=len(s["caps"]), formation_and_caps_area_m2=g.GetArea(),
    land_clearance_m=land.Boundary().Distance(g), reserves_checked=len(reserves), clearances_m={n:v for v,n in dist}),indent=2))
