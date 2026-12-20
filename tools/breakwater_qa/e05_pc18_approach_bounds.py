"""Reject infeasible E05 / K3-18 approach chords at 50 mm lateral spacing."""
import json
import math

from east_link_reservations import guards
from e05_pc18_ownership_screen import taper_form
from j17_preflight import authored_at, get, line, project
from next_road_spans import geometry, polygon


def screen():
    terrain = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    road = next(r["stations_m_x_z_y"] for r in terrain["road_profiles"] if r["id"] == "E05")
    route = next(r for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"] if r.get("id") == "K3-18")
    a, b = route["points"][-3:-1]
    length = math.dist(a, b)
    dx, dz = ((y-x)/length for x, y in zip(a, b))
    grid = terrain["grid"]
    form = taper_form(road, 31., 48.505, 44.233, .39, -1)
    hard = geometry(road, 31, 48.505, 5.46, 5.46, .025)
    reserved = guards("E05", get("R7_2_Traffic_and_Detail_Register.json"))
    corridor = line(route["points"]).Buffer(route["width"]/2)

    def macro(p):
        q = [(v-grid[f"{ax}_origin"])/grid["step"] for ax, v in zip(("x", "z"), p)]
        i, j = map(math.floor, q)
        f, g = q[0]-i, q[1]-j
        rows = grid["rows_z_cols_x"]
        w, x, y, z = rows[j][i], rows[j][i+1], rows[j+1][i], rows[j+1][i+1]
        return w+(x-w)*f+(y-w)*g if f+g<=1 else z+(y-z)*(1-f)+(x-z)*(1-g)

    def pavement(s, k):
        lo, hi = [(36.740, 40.930), (41.035, 45.225)][k]
        d = min(3.28, max(0., lo-s, s-hi))
        v = .12/(3.28-.55)
        rise = v*d*d/1.10 if d<.55 else (.12-v*(3.28-d)**2/1.10 if d>2.73 else v*(d-.275))
        return authored_at(road, s)[1]-.0676+.027+rise

    sides, south_edge = [[], []], []
    for i in range(71):
        u = -1.75+i/20
        p = (a[0]-u*dz-4*dx, a[1]+u*dx-4*dz)
        q = (b[0]-u*dz+4*dx, b[1]+u*dx+4*dz)
        chord = line([p, q])
        h, f = chord.Intersection(hard).GetPoints(), chord.Intersection(form).GetPoints()
        assert len(h)==len(f)==2
        for k in range(2):
            edge, toe = h[k][:2], f[k][:2]
            s = project(road, edge)[1]
            start, stop = pavement(s, k), macro(toe)
            run = math.dist(edge, toe)
            sign = 2*k-1

            def end_height(r):
                return macro((edge[0]+r*dx*sign, edge[1]+r*dz*sign))

            earliest = next(r/200 for r in range(math.ceil(run*200), 801)
                            if abs(end_height(r/200)-start)<=r/200*.053)
            sides[k].append(dict(offset_m=u, e05_station_m=s, edge_xz=edge, toe_xz=toe,
                                 delta_m=stop-start, run_m=run, mean_grade_pct=100*abs(stop-start)/run,
                                 first_mean_feasible_5mm_run_m=earliest))
            if k:
                south_edge.append(edge)
    candidates = []
    for run in [1.16, 1.5, 1.58, 1.6, 1.62, 1.65]:
        strip = polygon(south_edge+[(x+run*dx, z+run*dz) for x, z in south_edge[::-1]])
        extra = strip.Difference(form)
        bounds = {}
        for key, g in sorted(reserved.items()):
            distance = extra.Distance(g)
            if distance<.4 or key in ("K3-07", "K3-08", "W3-09", "W3-10", "PC18:1"):
                bounds[key] = dict(clearance_m=distance, overlap_m2=extra.Intersection(g).GetArea())
        candidates.append(dict(run_m=run, extra_m2=extra.GetArea(),
                               outside_k318_m2=extra.Difference(corridor).GetArea(), guards=bounds))
    result = {}
    for side, rows in zip(["positive", "negative"], sides):
        worst = max(rows, key=lambda r: r["mean_grade_pct"])
        result[side] = dict(fails_mean_5_3=sum(r["mean_grade_pct"]>5.3 for r in rows),
                            worst_mean=worst, max_required_5mm_run_m=max(r["first_mean_feasible_5mm_run_m"] for r in rows),
                            track_count=len(rows), tracks=rows)
    return dict(scope="PLAN_CHORD_REJECTION_ONLY_NO_MOUNT_OR_CREDIT", guards=len(reserved),
                sides=result, candidates=candidates)


if __name__=="__main__":
    print(json.dumps(screen(), sort_keys=True, separators=(",", ":")))
