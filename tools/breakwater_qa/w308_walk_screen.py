"""Check both emitted W3-08 reservations against the surveyed district."""
import json
import math
import re
from pathlib import Path

from k324_walk_screen import physical, hold_shapes, footprint_checks, get
from k324_walk_screen import reserve_geometry, add, cap, scale, strip, xy


def build():
    src = Path("examples/breakwater_r74/w308_walk/w308_walk.gd").read_text()

    def vec(name):
        values = re.search(rf"const {name} := Vector2\(([^)]+)\)", src)[1]
        return tuple(map(float, values.split(",")))

    base = Path("examples/breakwater_r74/k324_walk/k324_walk.gd").read_text()
    inset = float(re.search(r"const CAP_INSET := ([.\d]+)", base)[1])
    half = float(re.search(r"func walk_half_width\(\) -> float: return ([.\d]+)", src)[1])
    assert "Vector3(.12,1.14,2.82)" in src
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    own = next(row for row in plan["items"] if row["id"] == "W3-08")
    common, _, land = reserve_geometry()
    common.update({k: row[2] for k, row in hold_shapes(traffic).items()})
    for item in plan["items"]:
        if item["layer"] in ("paths", "roads", "skate_routes", "parking_access"):
            if (shape := physical(item)) is not None:
                common[item["id"]] = shape
    del common[own["id"]]
    guards = [(key, shape, shape.GetEnvelope()) for key, shape in common.items()]
    spans, decks = [], []
    for leg, name in [(3, "STRAIGHT"), (4, "DIAGONAL")]:
        lo, hi = vec(name)
        origin, direction = vec(name+"_ORIGIN"), vec(name+"_HEADING")
        start, end = own["points"][leg:leg+2]
        previous = sum(math.dist(a,b) for a,b in zip(own["points"][:leg],own["points"][1:leg+1]))
        length = math.dist(start, end)
        expected = tuple((b-a)/length for a,b in zip(start,end))
        assert previous < lo < hi < previous+length and half*2 == own["width"]
        assert math.dist(expected, direction) < 1e-8
        assert math.dist(origin, add(start,scale(lo-previous, expected))) < 1e-7
        far = add(origin, scale(hi-lo,direction))
        deck = strip(origin,far,direction,half+.16)
        caps = [cap(add(origin,scale(s-lo,direction)),direction,half+.16) for s in (lo+inset,hi-inset)]
        closest = footprint_checks(deck,guards,10)
        assert deck.IsValid() and land.Contains(deck) and closest[0][0] >= .4
        assert all(deck.Buffer(1e-8).Contains(panel) for panel in caps)
        spans.append(dict(plan_chainage_m=[lo,hi], centreline_m=hi-lo, footprint_m2=round(deck.GetArea(),8),
            end_points_xz=[xy(origin),xy(far)], cap_stations_m=[lo+inset,hi-inset],
            nearest_keepouts_m={k: round(d,8) for d,k in closest}))
        decks.append(deck)
    assert not decks[0].Intersects(decks[1])
    return dict(id=own["id"],clear_width_m=2*half,cap_size_m=[2.82,1.14,.12],
        protected_footprints=len(guards),separation_m=round(decks[0].Distance(decks[1]),8),spans=spans)


if __name__=="__main__":
    print(json.dumps(build(),indent=2,ensure_ascii=False))
