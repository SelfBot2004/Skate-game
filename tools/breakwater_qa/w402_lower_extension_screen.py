"""Screen an additional closed W402 first-leg leaf, with existing formation kept."""
import json
from pathlib import Path
import math

from k324_walk_screen import add, scale, strip, hold_shapes, reserve_geometry, physical
from next_road_spans import CLEAR, footprint_checks, get, polygon, rect
from west_footway_footprints import reserves
from e03_west_footprint import union

def context():
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    road = next(x for x in plan["items"] if x["id"] == "W402")
    a, b = road["points"][:2]
    length = math.dist(a, b)
    v = tuple((q-p)/length for p, q in zip(a, b))
    held = reserves()
    extra, _, land = reserve_geometry()
    held.update(extra)
    for row in plan["items"]:
        g = physical(row) if row["layer"] in ("paths", "roads", "parking_access", "skate_routes") else None
        if g is not None and row["id"] not in held:
            held[row["id"]] = g
    for k, row in hold_shapes(get("R7_2_Traffic_and_Detail_Register.json")).items():
        held[k] = row[2] if k not in held else row[2].Union(held[k])
    held.pop("W402")
    p = Path("docs/breakwater-docks/qa")
    prior = json.loads((p / "west-footway-native-footprints.json").read_text())
    for k in ("exact_prior_road_cuts", "exact_prior_road_caps"):
        held[k] = union(prior[k])
    for k, row in prior["walk"].items():
        held[k] = union(row["cut"] + row["caps"])
    pad = json.loads(Path("examples/breakwater_r74/j23_pad/j23-surface.json").read_text())
    held["J23ExactFormation"] = polygon(pad["formation_xz"])
    for row in pad["terminals"]:
        lo, hi, c = (row[k] for k in ("lo", "hi", "fixed"))
        # Conservative 180 mm either side, includes actual 180 mm panel.
        bounds = (lo,c-.18,hi,c+.18) if row["axis"] == "x" else (c-.18,lo,c+.18,hi)
        held["J23ExactTerminal:"+row["id"]] = rect(bounds)
    return a, v, length, held, land

def screen():
    a, v, length, held, land = context()
    indexed = [(k,g,g.GetEnvelope()) for k,g in held.items() if g.IsValid() and not g.IsEmpty()]
    assert len(indexed) == len(held)
    def probe(lo, hi):
        assert 0 < lo-1 < hi+1 < length
        # Matches 2.5 m surveyed width, 250 mm side tie, 1 m end blends.
        g = strip(add(a,scale(lo-1,v)), add(a,scale(hi+1,v)),v,1.50)
        near = footprint_checks(g,indexed,5.)
        return dict(hard_m=[lo,hi], formation_m=[lo-1,hi+1], footprint_m2=round(g.GetArea(),8),
                    overlap_prior_lower_m2=round(g.Intersection(held["W402LowerFootway"]).GetArea(),8),
                    overlap_j23_hold_m2=round(g.Intersection(held["J23"]).GetArea(),8),
                    exact_j23_formation_m=round(g.Distance(held["J23ExactFormation"]),8),
                    nearest_j23_panel_reserve_m=round(min(g.Distance(x) for k,x in held.items() if k.startswith("J23ExactTerminal:")),8),
                    closest_m={k:round(d,8) for d,k in near[:8]}, passed=bool(land.Contains(g) and (not near or near[0][0]>=CLEAR)))
    requested = probe(1.75,9.50)
    alternatives = [probe(i/4,j/4) for i in range(7,29) for j in range(i+4,39)]
    safe = sorted((r for r in alternatives if r["passed"]),key=lambda r:(-(r["hard_m"][1]-r["hard_m"][0]),r["hard_m"]))
    return dict(scope="PLAN_ONLY_NO_ROUTE_OR_METRES",minimum_clearance_m=CLEAR,guards=len(held),
                requested=requested,best_alternative=safe[0] if safe else None)

if __name__ == "__main__":
    print(json.dumps(screen(),indent=2))
