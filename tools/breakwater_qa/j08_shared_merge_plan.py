#!/usr/bin/env python3
"""Plan-only J08 single-owner feasibility: no held station or traffic is opened."""
import argparse
from itertools import combinations
import json
import math
from pathlib import Path

from live_road_opportunities import vehicle_access_reserves
from next_road_spans import authored_at, footprint_checks, geometry, get, line, point
from road_followup_audit import reserve_geometry

JUNCTION = "J08"
LAMP = "L-N03-14"
NAMES = ("N03", "N04", "N12")
WIDTH = {"N03": 7.3, "N04": 7., "N12": 6.}
LIMITS = {"N03": (394.25, 425.25), "N04": (165., 179.865), "N12": (63., 85.426)}
ROUND = 6
CLEAR = .40
FOOTWAY = 1.8
KERB = .16
CROWN = .02
MERGE = (65.5, 81.)


def project(profile, p):
    best = (math.inf,)
    for a, b in zip(profile, profile[1:]):
        dx, dz = b[1]-a[1], b[2]-a[2]
        if math.hypot(dx, dz) < 1e-9:
            continue
        t = min(1., max(0., ((p[0]-a[1])*dx+(p[1]-a[2])*dz)/(dx*dx+dz*dz)))
        q = (a[1]+dx*t, a[2]+dz*t)
        d = math.dist(p, q)
        if d < best[0]:
            best = (d, a[0]+t*(b[0]-a[0]), a[3]+t*(b[3]-a[3]), q, math.degrees(math.atan2(dz, dx)))
    return best


def pin(row, p):
    d, s, y, q, heading = project(row, p)
    return dict(s_m=round(s, ROUND), y_m=round(y, ROUND), offset_m=round(d, ROUND),
                xz_m=[round(v, ROUND) for v in q], surveyed_tangent_deg=round(heading, ROUND))


def mix(a, b, t):
    return a+(b-a)*t


def ease(t):
    t = max(0., min(1., t))
    return t*t*t*(10.-15.*t+6.*t*t)


def source_offset(profile, s, u):
    centre, y = authored_at(profile,s)
    a, _ = authored_at(profile,s-.12)
    b, _ = authored_at(profile,s+.12)
    size = math.dist(a,b)
    return (centre[0]-(b[1]-a[1])*u/size, centre[1]+(b[0]-a[0])*u/size), y


def fall(u):
    d=abs(u)
    return CROWN*(d*d/.48 if d<.24 else d-.12)


def shared_grade_witness(profiles):
    # Draft the N04 entry's crown onto the single N03 priority surface,
    # never onto an independently cut N04 slab at the confluence.
    a,b = 173.,179.865
    strips = {}
    for u in (-3.5, -1.75, 0., 1.75, 3.5):
        rows = []
        for i in range(61):
            s = mix(a,b,i/60.)
            pos,y = source_offset(profiles["N04"],s,u)
            dist,_,n03_y,*_ = project(profiles["N03"],pos)
            n03_y -= fall(dist)
            old = y-fall(u)
            proposal = mix(old,n03_y,ease((s-a)/(b-a)))
            rows.append((s,pos,old,proposal,n03_y))
        grade = max(abs((z[3]-x[3])/math.dist(x[1],z[1])) for x,z in zip(rows,rows[1:]))*100.
        strips[str(u)]={"max_vertical_revision_mm":round(max(abs(r[3]-r[2]) for r in rows)*1000.,ROUND),
                        "max_longitudinal_grade_pct":round(grade,ROUND),
                        "terminal_shared_grade_error_mm":round(abs(rows[-1][3]-rows[-1][4])*1000.,ROUND),
                        "unchanged_s173_tie_error_mm":round(abs(rows[0][3]-rows[0][2])*1000.,ROUND)}
    return {"n03_primary_crown_ratio":CROWN,"n04_n03_blend_s_m":[a,b],"sampled_n04_strips":strips,
            "native_requirements":["Single constrained-triangulated macro cut and collision surface.",
              "Recheck swept freight vehicles, practical corner radii and drainage depressions.",
              "First verify existing end feather heights, fills and frontage walks; keep every outside physical cap.",
              "No regrade inside protected lamp base, gate corridor, footway reserve or crossing ribbon."]}


def proposed_branch(profiles):
    """C2 blend weight to N03; source station is an address, not new mileage."""
    source = profiles["N12"]
    blend = []
    junction_pin=project(profiles["N03"], authored_at(source,LIMITS["N12"][1])[0])[1]
    n = math.ceil((LIMITS["N12"][1]-LIMITS["N12"][0])/.125)
    for i in range(n+1):
        s = mix(*LIMITS["N12"], i/n)
        raw, y = authored_at(source, s)
        n03_s = s - LIMITS["N12"][1] + junction_pin
        target, top = authored_at(profiles["N03"], n03_s)
        d = math.dist(raw,target)
        weight = ease((s-MERGE[0])/(MERGE[1]-MERGE[0]))
        xy = tuple(mix(a, b, weight) for a, b in zip(raw, target))
        blend.append((s, *xy, mix(y, top, weight), weight, d*weight, n03_s))
    return blend


def combine(to_union):
    it = iter(to_union)
    result = next(it)
    for shape in it:
        result = result.Union(shape)
    return result


def checks(shape, guards, land):
    assert shape.IsValid() and land.Contains(shape) and shape.Distance(land.Boundary()) > CLEAR
    near = footprint_checks(shape, guards, 10.)
    return {"area_m2":round(shape.GetArea(), ROUND),
            "minimum_m": {k:round(d, ROUND) for d,k in near},
            "conflicts":[k for d,k in near if d<CLEAR]}


def centre_sets(profile, widths):
    return {id:geometry(profile[id], *LIMITS[id], widths[id], widths[id], .07) for id in NAMES}


def low_side_walks(profiles):
    """Independent accessible alignment sketches; no junction crossings assumed."""
    def offset(id, s, dist):
        return source_offset(profiles[id],s,dist)[0]

    # A north-side perimeter line travels continuously past J08. Its outer
    # furniture remains distinct from the walk's unobstructed 1.80 m width.
    walk_half = FOOTWAY*.5
    border = KERB+walk_half+.01  # 10 mm plan sampling allowance outside the 160 mm kerb.
    n = [offset("N03", 394.25+i*.25, 3.65+border) for i in range(125)]
    # Lower side: around the outside of the freight merge toward the N04
    # western footway, keeping the lamp in the verge rather than the clear walk.
    a = [offset("N12",63.,-3.-border), (-86.50,315.15), (-81.,315.5),
         (-76.75,315.6), offset("N04",175.,3.5+border),
         offset("N04",173.,3.5+border), offset("N04",165.,3.5+border)]
    # N04 east side feeds the distinct N03 east outer walk. It does not cut
    # across the N04 mouth or pretend the held crossing has been installed.
    b = [offset("N04",165.,-3.5-border), offset("N04",174.,-3.5-border),
         (-63.9,317.8), (-60.,319.), offset("N03",425.25,-3.65-border)]
    detour = [offset("N04",161.5,-3.5-border), (-62.5,304.3), (-60.85,306.6), (-60.9,309.7),
              (-61.8,311.75), offset("N04",172.,-3.5-border)] + b[1:]
    return {"n03_north_through":n, "n12_south_to_n04_west":a,
            "n04_east_direct_blocked":b, "n04_east_lamp_bypass":detour}


def audit():
    t = get("R7_2_Traffic_and_Detail_Register.json")
    profile = {r["id"]:r["stations_m_x_z_y"] for r in
               get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    surveyed = {r["road"]:r for r in t["roads"] if r["road"] in NAMES}
    assert {id:r["width_m"] for id,r in surveyed.items()} == WIDTH
    rec = next(x for x in t["junctions"] if x["id"]==JUNCTION)
    master = get("Breakwater_Docks_Masterplan_R7_1.json")
    lamp = next(x for x in master["items"] if x["id"]==LAMP)
    reserves, groups, land = reserve_geometry()
    for r in groups.values():
        reserves.update(r)
    # The intended participants + J08 placeholder are under design only.
    # No exclusion for any crossing, footway, lamp, gate or other road.
    for id in (*NAMES,JUNCTION):
        reserves.pop(id)
    extra = vehicle_access_reserves(get("R7_4_Integration_and_Stunt_Register.json"),
                                    get("R7_3_Whole_Map_Corrections.json"))
    reserves.update(extra)
    guards = [(k,g,g.GetEnvelope()) for k,g in reserves.items()]

    survey_road = centre_sets(profile,{id:w*.5 for id,w in WIDTH.items()})
    survey_formation = centre_sets(profile,{id:w*.5+.83 for id,w in WIDTH.items()})
    survey_dual = centre_sets(profile,{id:w*.5+2.61 for id,w in WIDTH.items()})
    overlap = {a+"x"+b:round(survey_formation[a].Intersection(survey_formation[b]).GetArea(),ROUND)
               for a,b in combinations(NAMES,2)}
    independent = combine(survey_road[id] for id in NAMES)
    branch = proposed_branch(profile)
    edited_profile = {**profile, "N12":[row[:4] for row in branch]}
    edited_road = centre_sets(edited_profile,{id:w*.5 for id,w in WIDTH.items()})
    merged = combine(edited_road[id] for id in NAMES)
    lamp_clear = reserves[LAMP]
    walks = low_side_walks(profile)
    protected_walks = {id:line(path).Buffer(FOOTWAY*.5,32) for id,path in walks.items()}
    walk_checks = {}
    for id,g in protected_walks.items():
        row = checks(g, guards, land)
        row["asphalt_overlap_area_m2"] = round(g.Intersection(merged).GetArea(), ROUND)
        row["minimum_asphalt_gap_m"] = round(g.Distance(merged),ROUND)
        # Native detailed corners require the full kerb separation everywhere.
        row["footway_passes_plan"] = not row["conflicts"] and row["minimum_asphalt_gap_m"] >= KERB
        walk_checks[id]=row

    held={id:[(q["from_m"],q["to_m"]) for q in surveyed[id]["sections"]
              if q["type"]=="hold" and q["to_m"]>LIMITS[id][0] and q["from_m"]<LIMITS[id][1]] for id in NAMES}
    road_check = checks(merged,guards,land)
    raw_grade_delta=max(abs(y-authored_at(profile["N12"],s)[1]) for s,_,_,y,*_ in branch)
    longitudinal = [abs((b[3]-a[3])/math.dist(a[1:3],b[1:3])) for a,b in zip(branch,branch[1:])]
    report = dict(status="PLANNING_ONLY_J08_REMAINS_CLOSED", junction_xz_m=rec["point_xz"],
                  unique_credit_m=0, surveyed_widths_m=WIDTH, screened_domain_s_m=LIMITS, registered_holds=held,
                  unaltered_vehicle_gate_reserves=len(extra), protected_footprint_count=len(reserves),
                  grade_at_junction={id:pin(profile[id],rec["point_xz"]) for id in NAMES},
                  lamp={"id":LAMP,"point_xz":lamp["point"],"protected_radius_m":.65,"minimum_separation_m":CLEAR,
                        "n03_projection":pin(profile["N03"],lamp["point"]),"n12_projection":pin(profile["N12"],lamp["point"]),
                        "ground_treatment":"No mesh or grade change under fixed lamp support unless separately authorized."},
                  exact_prior_tie_conditions={"N03_west":{"chainage_m":394.25,"compact_lateral_m":2.0,
                      "requirement":"Prior capped maintenance approach is not this surveyed axis at its end; design an explicit offset transition."},
                    "N03_east":{"chainage_m":425.25,"requirement":"Match unchanged arm and retain its outside stop unless separately tested."},
                    "N04_south":{"chainage_m":165.,"requirement":"East walk detour begins at s161.5 in prior approach territory; check its exact native tie and lamp foundation."},
                    "N12_west":{"chainage_m":63.,"requirement":"Validate actual terminal elevation, both feet and full-width swept clearance; no cap retirement in this screen."}},
                  shared_grade=shared_grade_witness(profile),
                  baseline={"raw_compact_formation_overlap_m2":overlap,
                            "independent_asphalt":checks(independent,guards,land),
                            "independent_dual_formation":checks(combine(survey_dual.values()),guards,land),
                            "lamp_overlap_m2_in_n12_formation":round(survey_formation["N12"].Intersection(lamp_clear).GetArea(),ROUND)},
                  keep_lamp_early_merge={"branch_blend_n12_s_m":MERGE,"max_centre_shift_m":round(max(r[5] for r in branch),ROUND),
                                         "max_grade_adjustment_mm":round(raw_grade_delta*1000.,ROUND),
                                         "max_branch_longitudinal_grade_pct":round(max(longitudinal)*100.,ROUND),
                                         "carriageway":road_check,"footways":walk_checks,
                                         "asphalt_owner_polygon_count":1 if merged.GetGeometryName()=="POLYGON" else merged.GetGeometryCount(),
                                         "terrain_cut_status":"NOT DESIGNED: pavement and clear walking space only; kerb solids, closed ends, feather and foundation fit not tested."})
    shapes = [("survey independent asphalt",independent), ("one owner asphalt study",merged), (LAMP,lamp_clear)]
    shapes.extend((id,g) for id,g in protected_walks.items())
    for id, g in reserves.items():
        if id!=LAMP and merged.Distance(g)<12.:
            shapes.append((id,g))
    return report, {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"id":n},
                    "geometry":json.loads(g.ExportToJson())} for n,g in shapes]}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--report",type=Path)
    p.add_argument("--geojson",type=Path)
    args=p.parse_args()
    report, geo=audit()
    txt=json.dumps(report,indent=2)+"\n"
    if args.report:
        args.report.write_text(txt)
    else:
        print(txt,end="")
    if args.geojson:
        args.geojson.write_text(json.dumps(geo, indent=2)+"\n")


if __name__=="__main__":
    main()
