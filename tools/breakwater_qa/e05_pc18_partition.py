"""Plan-only E05/PC18/K3-18 ownership screen. Never makes or credits geometry."""
import json
from east_link_reservations import guards
from next_road_spans import geometry, get, line, point


def audit():
    terrain = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    road = next(r for r in terrain["road_profiles"] if r["id"] == "E05")
    route = next(i for i in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
                 if i["id"] == "K3-18")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    pc = next(x for x in traffic["physical_crossing_candidates"] if x["id"] == "PC18")
    holds = next(x["sections"] for x in traffic["roads"] if x["road"] == "E05")
    held = next((x["from_m"], x["to_m"]) for x in holds
                if x["type"] == "hold" and x["from_m"] < pc["chainage_m"] < x["to_m"])
    rows = road["stations_m_x_z_y"]
    a, b = 31., held[1] + 1.25
    shape = lambda width: geometry(rows, a, b, width, width, .025)
    road_form, asphalt = shape(6.11), shape(3.50)
    reservations = guards("E05", traffic)
    pc_res = reservations["PC18:1"]
    path_core = line(route["points"]).Buffer(route["width"] / 2)
    # Keep the entire road/path overlap in one shared collider, and do not
    # confuse the much broader planning reservation with physical path width.
    shared = road_form.Intersection(path_core)
    exclusive = road_form.Difference(path_core)
    pc_approach = line(pc["ends"][0])
    area = lambda g: round(g.GetArea(), 6)
    native_axis = line([tuple(p[1:3]) for p in rows])
    intersection = native_axis.Intersection(line(route["points"]))
    return {
        "status": "PLAN_ONLY_NO_NATIVE_CUT_OR_CREDIT", "road_s_m": [a, b],
        "existing_hard_end_retained_s_m": a, "registered_hold_s_m": list(held),
        "scope": "conservative authored-axis partition; not a designed grade or admissible release",
        "proposed_formation_m2": area(road_form), "road_exclusive_m2": area(exclusive),
        "shared_road_k318_core_m2": area(shared),
        "shared_k318_inside_asphalt_m2": area(asphalt.Intersection(path_core)),
        "shared_k318_outside_asphalt_m2": area(shared.Difference(asphalt)),
        "pc18_reserve_intersection_m2": area(road_form.Intersection(pc_res)),
        "asphalt_pc18_reserve_intersection_m2": area(asphalt.Intersection(pc_res)),
        "areas_conserved": road_form.SymmetricDifference(shared.Union(exclusive)).GetArea() < 1e-7,
        "old_crossing_to_path_centre_m": round(pc_approach.Distance(line(route["points"])), 6),
        "road_path_sampled_axis_intersections_wkt": intersection.ExportToWkt(),
        "pc18_nominal_to_sampled_path_axis_m": round(point(pc["point_xz"]).Distance(line(route["points"])), 6),
        "other_guards_at_less_than_point4_m": {
            k: {"distance_m": round(road_form.Distance(v), 6),
                "overlap_m2": area(road_form.Intersection(v))}
            for k, v in sorted(reservations.items())
            if k not in {"PC18:1", "K3-18"} and road_form.Distance(v) < .4
        },
    }


if __name__ == "__main__":
    print(json.dumps(audit(), indent=2, sort_keys=True))
