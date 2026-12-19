"""Plan-only N08 continuity screen; does not instantiate pavement or remove holds."""
import argparse
import json
import math
from pathlib import Path

from next_road_spans import (
    ADVISORY, CLEAR, authored_at, get, line, point, polygon, registered_buffers, site,
)

TARGET = Path("docs/breakwater-docks/qa/n08-gap-screen.json")
ROAD = "N08"
ASPHALT_HALF, KERB, WALK, FEATHER = 3.50, .16, 1.80, .65
WALK_OUTER = ASPHALT_HALF + KERB + WALK
FORMATION_HALF = WALK_OUTER + FEATHER
DRIVE_HEADING, DRIVE_RADIUS = 10., 10.
WALK_HEADING, WALK_RADIUS = 25., 4.


def station_grid(lo, hi, step):
    n = math.ceil((hi-lo)/step)
    return [lo+(hi-lo)*i/n for i in range(n+1)]


def bell(s, lo, hi):
    """C2 tie-in: position, heading and curvature of the added offset vanish at the portals."""
    if not lo < s < hi:
        return 0.
    t = (s-lo)/(hi-lo)
    return (4*t*(1-t))**3


def normal(axis, s):
    a, b = axis(s-.12), axis(s+.12)
    dx, dz = b[0]-a[0], b[1]-a[1]
    d = math.hypot(dx,dz)
    return dz/d, -dx/d  # East-facing; native plus-u faces west on this stretch.


def shift(axis, s, east):
    p, n = axis(s), normal(axis, s)
    return p[0]+east*n[0], p[1]+east*n[1]


class InvalidFootprint(ValueError):
    pass


def strip(axis, stations, west, east):
    g = polygon([shift(axis,s,west) for s in stations]
                + [shift(axis,s,east) for s in reversed(stations)])
    if not g.IsValid() or g.GetArea() <= 0.:
        raise InvalidFootprint("Offset boundaries self-intersect or have no area")
    return g


def curve_metrics(axis, base, stations):
    angle = 0.
    curvature = 0.
    for s in stations:
        h = .02
        a, b, c = axis(s-h), axis(s), axis(s+h)
        u, v = (b[0]-a[0],b[1]-a[1]), (c[0]-b[0],c[1]-b[1])
        w = (c[0]-a[0],c[1]-a[1])
        p, q = base(s-h), base(s+h)
        d = (q[0]-p[0],q[1]-p[1])
        cross = abs(w[0]*d[1]-w[1]*d[0])
        angle = max(angle,math.degrees(math.atan2(cross,w[0]*d[0]+w[1]*d[1])))
        curvature = max(curvature,2*abs(u[0]*v[1]-u[1]*v[0])
                        /(math.hypot(*u)*math.hypot(*v)*math.hypot(*w)))
    return dict(max_heading_deflection_deg=round(angle,5),min_local_radius_m=round(1/curvature,5))


def nearest(g, reserves):
    pairs=sorted((g.Distance(other),key) for key,other in reserves.items())
    return dict(nearest_m={key:round(dist,5) for dist,key in pairs[:7]},
                below_clearance=[key for dist,key in pairs if dist < CLEAR],
                lamp_overlap_m2=round(g.Intersection(reserves["L-N08-02"]).GetArea(),6))


def analyze(step=.025):
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    ledger=get("R74_Road_Staging_Public_Handoff.json")[ROAD]
    spans=sorted(x["s_m"] for x in ledger)
    if spans != [[17.75,42.25],[47.5,72.25]]:
        raise ValueError("N08 portals changed; reselect the splice against current native evidence")
    lo,hi=spans[0][1],spans[1][0]
    items={x["id"]:x for x in plan}
    survey=next(r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if r["id"]==ROAD)
    if any(x["id"]==ROAD for x in overlay["terrain_profile_overrides"]):
        raise ValueError("N08 has a new survey override")
    if any(s["type"]=="hold" and s["from_m"]<hi and s["to_m"]>lo
           for road in traffic["roads"] if road["road"]==ROAD for s in road["sections"]):
        raise ValueError("A register hold now crosses the proposed gap")
    base=lambda s:authored_at(survey,s)[0]
    reserve={}
    for x in plan:
        if x["id"]==ROAD or x["layer"] in ADVISORY:
            continue
        g=site(x)
        if g is not None and not g.IsEmpty():
            reserve[x["id"]]=g if g.IsValid() else g.MakeValid()
    for r in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(r["ends"]):
            reserve[f"{r['id']}:{i+1}"]=line(ends).Buffer(.5,24)
    for r in traffic["junctions"]:
        reserve[r["id"]]=point(r["point_xz"]).Buffer(.75,24)
    reserve.update(registered_buffers(traffic)[ROAD])
    for r in overlay["ground_stunt_assembly_register"]:
        reserve[r["id"]+"-real"]=polygon(r["envelope_polygon_xz"])
        reserve[r["id"]+"-access"]=line(r["access_link_xz"]).Buffer(.3,24)
    drain=items["D-N08-02"]["point"]
    def gutter(axis,stations):
        # Design target only: distance from fixed drain point to the east asphalt edge.
        return round(line([shift(axis,s,ASPHALT_HALF) for s in stations]).Distance(point(drain)),5)
    cases={}
    for key,(a,b,amplitude) in {
        "as_surveyed":(lo,hi,0.),
        "offset_between_fixed_portals":(lo,hi,-1.20),
        "long_road_reprofile":(28.,62.,-1.20),
    }.items():
        axis=(lambda s:shift(base,s,amplitude*bell(s,a,b))) if amplitude else base
        grid=station_grid(a,b,step)
        try:
            case=nearest(strip(axis,grid,-FORMATION_HALF,FORMATION_HALF),reserve)
        except InvalidFootprint as err:
            case={"invalid_footprint":str(err)}
        case.update(curve_metrics(axis,base,grid),portals_s=[a,b],
                    max_signed_offset_m=amplitude,drain_to_east_asphalt_edge_m=gutter(axis,grid))
        case["fits_plan_alignment_screen"]="invalid_footprint" not in case and not case["below_clearance"] and (
            case["max_heading_deflection_deg"]<=DRIVE_HEADING and case["min_local_radius_m"]>=DRIVE_RADIUS)
        cases[key]=case
    grid=station_grid(lo,hi,step)
    no_feather=nearest(strip(base,grid,-WALK_OUTER,WALK_OUTER),reserve)
    # Keep asphalt, east kerb and west walk on survey. Detour only the east walk.
    a,b=19.,71.
    dgrid=station_grid(a,b,step)
    fixed=strip(base,dgrid,-FORMATION_HALF,ASPHALT_HALF+KERB)
    detours={}
    def screen_detour(offset):
        axis=lambda s:shift(base,s,ASPHALT_HALF+KERB+WALK/2+offset*bell(s,a,b))
        walk=strip(axis,dgrid,-(WALK/2+FEATHER),WALK/2+FEATHER)
        result=nearest(fixed.Union(walk),reserve)
        result.update(curve_metrics(axis,base,dgrid),portals_s=[a,b],
                      maximum_added_walk_offset_m=offset,
                      drain_to_east_asphalt_edge_m=gutter(base,dgrid))
        result["fits_plan_alignment_screen"]=not result["below_clearance"] and (
            result["max_heading_deflection_deg"]<=WALK_HEADING and result["min_local_radius_m"]>=WALK_RADIUS)
        return result
    for offset in (3.55,4.15):
        detours[str(offset)]=screen_detour(offset)
    return dict(status="PLAN_ONLY_BOTH_N08_FIXTURES_REMAIN_CAPPED",hard_gap_s=[lo,hi],
                hard_gap_m=hi-lo,asphalt_width_m=2*ASPHALT_HALF,clear_footway_width_m=WALK,
                formation_half_m=FORMATION_HALF,east_lamp_reserve_radius_m=.65,
                minimum_reserve_clearance_m=CLEAR,reserve_count=len(reserve),step_m=step,
                plan_screen=dict(road_max_heading_deflection_deg=DRIVE_HEADING,
                                 road_min_local_radius_m=DRIVE_RADIUS,walk_max_heading_deflection_deg=WALK_HEADING,
                                 walk_min_local_radius_m=WALK_RADIUS),
                full_width_cases=cases,hard_surface_only_without_feather_diagnostic=no_feather,
                east_walk_detours=detours,
                limits="Fictional game-map plan distances only. The 2D detour screen does not resolve grading, drainage, collision, terrain ownership, actual cap envelopes, riding or route opening. The long options alter parts of both capped fixtures if pursued.")


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify",action="store_true")
    args=parser.parse_args()
    report=analyze()
    result=json.dumps(report,indent=2)+"\n"
    if args.verify and TARGET.read_text()!=result:
        raise SystemExit("N08 gap screening evidence changed")
    print(result,end="")


if __name__=="__main__":
    main()
