"""Exact GDAL shape and owner partition for the proposed E05/PC18 crossing."""
import json
import math

from east_link_reservations import guards
from j17_preflight import authored_at
from next_road_spans import geometry, get, line, polygon
from e05_pc18_extended_screen import audit as prior_screen


def taper_form(rows, a, b, start, reduction, side):
    count = math.ceil((b-a)/.025)
    sides = [[], []]
    for i in range(count+1):
        s = a+(b-a)*i/count
        p, _ = authored_at(rows, s)
        x, _ = authored_at(rows, s-.12)
        y, _ = authored_at(rows, s+.12)
        d = math.dist(x, y)
        normal = ((x[1]-y[1])/d, (y[0]-x[0])/d)
        q = min(1., max(0., (s-start)/(b-start)))
        blend = q*q*(3.-2.*q)
        for k, sign in enumerate((1, -1)):
            width = 6.11 - (reduction*blend if side == sign else 0.)
            sides[k].append(tuple(v+sign*u*width for v, u in zip(p, normal)))
    return polygon(sides[0]+sides[1][::-1])


def mm_area(a, b):
    return a.Intersection(b).GetArea()


def audit():
    previous = prior_screen()
    a, mid, b = (previous[k] for k in ("existing_hard_end_and_cap_held_s_m",
                                         "prior_screen_end_s_m", "extended_screen_end_s_m"))
    terrain = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    rows = next(r["stations_m_x_z_y"] for r in terrain["road_profiles"] if r["id"] == "E05")
    reserved = guards("E05", get("R7_2_Traffic_and_Detail_Register.json"))
    baseline = taper_form(rows, a, b, mid, 0., 1)
    # Lock dual 1.8 m sidewalks, 160 mm kerbs, and 7 m carriageway.
    hard = geometry(rows, a, b, 5.46, 5.46, .025)
    choices = []
    for sign in (1, -1):
        for n in range(1, 66):
            g = taper_form(rows, a, b, mid, n/100., sign)
            if g.IsValid() and g.Distance(reserved["K3-07"]) >= .10:
                choices.append((n, sign, g))
                break
    if not choices:
        raise ValueError("No taper found within feather")
    n, sign, form = min(choices, key=lambda c: c[:2])
    route = next(i for i in get("Breakwater_Docks_Masterplan_R7_1.json")["items"] if i["id"] == "K3-18")
    path = line(route["points"]).Buffer(route["width"]/2)
    shared = form.Intersection(path)
    # One road crown/kerb master owns all crossing XY within formation.
    # The path's independent footprint ends on the formation boundary.
    path_outside = path.Difference(form)
    road_outside = form.Difference(shared)
    checks = {}
    for name, guard in sorted(reserved.items()):
        old = mm_area(baseline, guard)
        new = mm_area(form, guard)
        assert new <= old+1e-8, name
        if form.Distance(guard) < .4 or name in ("K3-07", "K3-18", "PC18:1", "X71-018"):
            checks[name] = {"before_m2": round(old, 6), "after_m2": round(new, 6),
                            "clearance_m": round(form.Distance(guard), 6)}
    assert hard.Difference(form).GetArea() < 1e-8
    assert mm_area(road_outside, shared) < 1e-8 and mm_area(form, path_outside) < 1e-8
    assert baseline.SymmetricDifference(form).Difference(
        geometry(rows, mid, b, 6.11, 6.11, .025)).GetArea() < .001
    return {"status": "PLAN_ONLY_NO_NATIVE_GRADE_OR_CREDIT", "guard_count": len(reserved),
            "start_hard_cap_s_m": a, "taper_limits_s_m": [mid,b],
            "feather_min_width_m": round(.65-n/100., 6),
            "outer_taper_side_sign": sign, "outer_taper_max_reduction_m": n/100.,
            "removed_formation_m2": round(baseline.Difference(form).GetArea(), 6),
            "shared_crossing_road_master_m2": round(shared.GetArea(), 6),
            "path_approach_outside_road_master_m2": round(path_outside.GetArea(), 6),
            "road_outside_shared_m2": round(road_outside.GetArea(), 6),
            "hard_footprint_lost_m2": round(hard.Difference(form).GetArea(), 8),
            "enforced_no_additional_guard_overlap": True, "guards": checks}


if __name__ == "__main__":
    print(json.dumps(audit(), indent=2, sort_keys=True))
