"""Conservative CAD screening for two independent N05 capped approach trials."""
import argparse
import json
import math
from pathlib import Path
from e03_west_footprint import union
from j17_preflight import authored_at
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

MANIFEST = Path("examples/breakwater_r74/n05_welfare_bounded/spans.json")

def build(cuts=None):
    common, widened, land = reserve_geometry()
    reserves = common | widened["N05"]
    reserves.pop("N05")
    guards = [(key, g, g.GetEnvelope()) for key, g in reserves.items()]
    profile = next(r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]
                   if r["id"] == "N05")
    def base(s):
        return authored_at(profile, s)[0][:2]
    def point_at(s, half):
        x, z = base(s)
        ax, az = base(s - .12)
        bx, bz = base(s + .12)
        dx, dz = bx - ax, bz - az
        h = math.hypot(dx, dz)
        return (x - half*dz/h, z + half*dx/h)
    def center(s):
        return point_at(s, .75)
    def edge(s, u):
        x, z = center(s)
        ax, az = center(s - .12)
        bx, bz = center(s + .12)
        dx, dz = bx - ax, bz - az
        h = math.hypot(dx, dz)
        return (x - u*dz/h, z + u*dx/h)
    def ribbon(a, b, width):
        n = math.ceil((b-a)/.05)
        ss = [a + (b-a)*i/n for i in range(n+1)]
        return polygon([edge(s,width) for s in ss] + [edge(s,-width) for s in ss[::-1]])
    done = []
    for row in json.loads(MANIFEST.read_text())["spans"]:
        a, b = row["start_m"], row["end_m"]
        # +0.05 m each side for terminal-cap/boundary conservatism.
        g = ribbon(a-1.25,b+1.25,3.34)
        assert g.IsValid() and land.Contains(g)
        near = footprint_checks(g, guards, 6.)
        assert near and near[0][0] >= .4, near
        exact = None
        if cuts is not None:
            actual = union(cuts[row["id"]])
            assert actual.IsValid() and actual.GetGeometryName() == "POLYGON" and land.Contains(actual)
            exact_near = footprint_checks(actual, guards, 6.)
            assert exact_near and exact_near[0][0] >= .4, exact_near
            exact = dict(formation_m2=round(actual.GetArea(),6), nearest_reserves=[
                dict(id=i,clearance_m=round(d,6)) for d,i in exact_near[:8]])
        done.append(dict(exact_cut=exact,id=row["id"], hard_s_m=[a,b], hard_m=b-a, formation_s_m=[a-1.25,b+1.25],
                         nearest_reserves=[dict(id=i,clearance_m=round(d,6)) for d,i in near[:8]]))
    return dict(status="GODOT_GENERATOR_CUT_AND_CONSERVATIVE_CAP_SCREEN" if cuts is not None else "CONSERVATIVE_PLAN_SCREEN_ONLY", surveyed_width_m=5.5, survey_offset_m=.75,
                shoulder="compact shoulders/no footway", tested_reserves=len(guards),
                candidate_metres=sum(r["hard_m"] for r in done), spans=done)

if __name__=="__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot-log",type=Path)
    a = p.parse_args()
    exact = None
    if a.godot_log:
        log = next(s for s in a.godot_log.read_text().splitlines() if s.startswith("N05_CUTS "))
        raw = json.loads(log.removeprefix("N05_CUTS "))
        assert not raw["rejected"], raw["rejected"]
        exact = raw["cuts"]
    print(json.dumps(build(exact),indent=2))
