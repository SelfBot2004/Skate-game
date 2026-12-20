#!/usr/bin/env python3
"""OGR screen for a single compact owner. Does not change the staged map."""
import json
import math
from j08_shared_merge_plan import source_offset
from j17_preflight import authored_at, get, polygon
from live_road_opportunities import vehicle_access_reserves
from next_road_spans import geometry
from road_followup_audit import reserve_geometry

SEAM, OLD_FEATHER, NEW_HARD, NEW_FEATHER = 394.25, 395.50, 398.25, 399.50
WIDTH = 4.19


def audit(*, footprint_only=False):
    integration = get("R7_4_Integration_and_Stunt_Register.json")
    profiles = {r["id"]: r for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({r["id"]: r for r in integration["terrain_profile_overrides"]})
    base = profiles["N03"]["stations_m_x_z_y"]
    # Keep the exact +2 m offset on both sides of the seam.
    def centre(s, displacement=0.):
        t = min(1., max(0., (s-SEAM-.12)/(NEW_FEATHER-SEAM-.12)))
        smooth = t*t*t*(10.+t*(-15.+6.*t))
        return source_offset(base, s, 2.+smooth*displacement)[0]

    def edge(s, u, displacement):
        x,z = centre(s,displacement)
        a,b = centre(s-.12,displacement), centre(s+.12,displacement)
        length = math.dist(a,b)
        return x-u*(b[1]-a[1])/length, z+u*(b[0]-a[0])/length

    def strip(a,b,width,displacement=0.):
        stations = [a+i*(b-a)/round(40*(b-a)) for i in range(round(40*(b-a))+1)]
        g = polygon([edge(s,width,displacement) for s in stations] +
                    [edge(s,-width,displacement) for s in reversed(stations)])
        if not g.IsValid():
            raise ValueError("invalid compact footprint")
        return g

    guards, groups, land = reserve_geometry()
    for group in groups.values():
        guards.update(group)
    guards.update(vehicle_access_reserves(integration, get("R7_3_Whole_Map_Corrections.json")))
    holds = next(x for x in get("R7_2_Traffic_and_Detail_Register.json")["roads"] if x["road"] == "N03")["sections"]
    next_hold = min(x["from_m"] for x in holds if x["type"] == "hold" and x["from_m"] > SEAM)
    old = strip(SEAM, OLD_FEATHER, WIDTH)
    patch = strip(SEAM, NEW_FEATHER, WIDTH)
    added = strip(OLD_FEATHER, NEW_FEATHER, WIDTH)
    retained = strip(SEAM-1, SEAM, WIDTH)
    gaps = sorted((round(added.Distance(g),6),k) for k,g in guards.items() if k != "N03")
    n12_stock_formation = geometry(profiles["N12"]["stations_m_x_z_y"], 45., 64.25, 5.61, 5.61, .025)
    if footprint_only:
        return added, strip(SEAM, NEW_HARD, 3.65), guards, n12_stock_formation, land
    points = {s: [*centre(s), authored_at(base,s)[1]] for s in (SEAM, OLD_FEATHER, NEW_HARD, NEW_FEATHER)}
    alternatives = []
    for displacement in (-1., -.75, -.5, .5, .75, 1., 1.25, 1.5):
        try:
            variant = strip(SEAM, NEW_FEATHER, WIDTH, displacement)
        except ValueError:
            alternatives.append({"terminal_additional_offset_m":displacement, "invalid_self_intersection":True})
            continue
        # Check every portion that leaves the old occupied footprint; a lateral
        # shift can create new land even within the old feather station range.
        expansion = variant.Difference(old)
        nearest = sorted((round(expansion.Distance(g),6),k) for k,g in guards.items() if k != "N03")
        alternatives.append({
            "terminal_additional_offset_m":displacement,
            "expansion_m2":round(expansion.GetArea(),6),
            "vacated_old_feather_m2_needs_exact_macro_restore":round(old.Difference(variant).GetArea(),6),
            "nearest_guard_m":[nearest[0][1],nearest[0][0]],
            "n12_reserved_overlap_m2":round(expansion.Intersection(guards["N12"]).GetArea(),6),
        })
    return {
        "alternate_shift_screen":alternatives,
        "status":"PLAN_ONLY_UNMOUNTED",
        "credit_m":0,
        "replace_old_feather_s_m":[SEAM,OLD_FEATHER],
        "candidate_new_hard_s_m":[SEAM,NEW_HARD],
        "candidate_new_outer_feather_s_m":[NEW_HARD,NEW_FEATHER],
        "next_surveyed_hold_s_m":next_hold,
        "margin_to_hold_m":round(next_hold-NEW_FEATHER,6),
        "keep_original_panel_s_m":394.09,
        "centre_x_z_y_by_station":points,
        "existing_feather_m2":round(old.GetArea(),6),
        "existing_feather_not_absorbed_m2":round(old.Difference(patch).GetArea(),6),
        "overlap_retained_upstream_formation_m2":round(retained.Intersection(patch).GetArea(),6),
        "new_external_footprint_m2":round(added.GetArea(),6),
        "added_footprint_within_land":land.Contains(added),
        "n12_entire_reserved_corridor_overlap_m2":round(added.Intersection(guards["N12"]).GetArea(),6),
        "distance_to_n12_conservative_existing_formation_m":round(added.Distance(n12_stock_formation),6),
        "guard_count_including_j08":len(gaps),
        "new_footprint_guard_clearances_within_8_m":[[k,d] for d,k in gaps if d<=8],
    }


if __name__=="__main__":
    print(json.dumps(audit(),indent=2,sort_keys=True))
