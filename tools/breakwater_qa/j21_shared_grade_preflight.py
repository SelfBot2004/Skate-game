"""Reproduce the J21/PC34 geometric dependency, without authoring road or route permissions."""
import json
import math

from east_link_reservations import guards
from n08_gap_screen import authored_at, get, line, station_grid, strip


def smooth(k):
    k = max(0., min(1., k))
    return k**3*(10.+k*(-15.+6.*k))


def datum_at(rows, s):
    return authored_at(rows, s)[1]


def run():
    terrain = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    specs = {x["id"]: x for x in traffic["junctions"]}
    assert specs["J21"]["point_xz"] == [-20,84]
    roads = {x["id"]: x["stations_m_x_z_y"] for x in terrain["road_profiles"]}
    paths = {x["id"]: x["stations_m_x_z_y"] for x in terrain["walking_and_skate_profiles"]}
    c05 = lambda s: authored_at(roads["E05"], s)[0]
    s06 = lambda s: authored_at(roads["E06"], s)[0]

    # E06 existing P72 approach moves away from the parking boundary by
    # 0.55m. Any future return to survey must start after the existing stop.
    def c06(s, return_to_survey):
        x, z = s06(s)
        q = min(s,65.798)
        a, b = s06(q-.12), s06(q+.12)
        dx, dz = b[0]-a[0], b[1]-a[1]
        n = math.hypot(dx,dz)
        k = 1.-smooth((s-55.75)/(65.798-55.75)) if return_to_survey else 1.
        return x+.55*k*dz/n, z-.55*k*dx/n

    def strip06(fn, lo, hi):
        # Signed strip widths follow actual north-end P72 shared scene:
        # +u Godot selects short parking-side verge; n08 strip is reversed.
        return strip(fn, station_grid(lo, hi, .025), -3.21, 5.36)

    guard = guards("E05", traffic)
    e05 = strip(c05,station_grid(76.874,95.945,.025),-6.11,6.11)
    stations = station_grid(76.874,95.945,.025)
    as05 = strip(c05,stations,-3.5,3.5)
    wk05 = strip(c05,stations,-5.46,5.46)
    e06raw = strip06(lambda s:c06(s,False),55.75,65.798)
    e06fit = strip06(lambda s:c06(s,True),55.75,65.798)
    pc = guard["PC34:1"]
    path = guard["W3-10"]
    crossings = {x["id"]:x for x in traffic["physical_crossing_candidates"]}
    crossing = crossings["PC34"]
    path_rows = paths["W3-10"]
    pc_line = line(crossing["ends"][0])
    joint_xz = tuple(specs["J21"]["point_xz"])
    e05_s = min(station_grid(76.874,95.945,.005),key=lambda s:math.dist(c05(s),joint_xz))
    e06_y = datum_at(roads["E06"],65.798)
    e05_y = datum_at(roads["E05"],e05_s)
    p_s = min(station_grid(22,40,.005),key=lambda s:math.dist(authored_at(path_rows,s)[0],tuple(crossing["point_xz"])))
    p_y = datum_at(path_rows,p_s)

    def areas(poly):
        result = {}
        for key in ["W3-10","PC34:1","P72","P72-W","P72-D","X71-037"]:
            result[key] = round(poly.Intersection(guard[key]).GetArea(),6)
        return result

    e06_curved = lambda s:c06(s,True)
    # Central slope bound for a continuous E06 shift. The correction is
    # enforced by function shape only and is not a swept path.
    extra_slope = 0.
    for s in station_grid(55.76,65.78,.025):
        a,b = e06_curved(s-.005),e06_curved(s+.005)
        c,d = s06(s-.005),s06(s+.005)
        extra_slope = max(extra_slope,math.degrees(abs(math.atan2(b[1]-a[1],b[0]-a[0])-math.atan2(d[1]-c[1],d[0]-c[0]))))

    return {
        "status":"PLAN_ONLY_HELD_J21_AND_PC34_NOT_AUTHORIZED_FOR_MESH",
        "J21":{"point_xz":joint_xz,"E05_nearest_s_m":round(e05_s,4),
               "E05_offset_m":round(math.dist(c05(e05_s),joint_xz),6),
               "E05_crown_datum_m":round(e05_y,6),"E06_crown_datum_m":e06_y,
               "crown_datum_delta_mm":round(1000*(e06_y-e05_y),4),
               "E05_hold_screen_span_m":[76.874,95.945],"E06_current_held_end_s_m":55.75,
               "E06_unbuilt_to_junction_m":round(65.798-55.75,3)},
        "PC34":{"crossing_s_E05_m":crossing["chainage_m"],"distance_centre_to_J21_m":round(math.dist(crossing["point_xz"],joint_xz),6),
                "crossing_centreline_m":round(pc_line.Length(),6),
                "W3_10_centreline_height_m":round(p_y,6),
                "E05_crown_height_m":round(datum_at(roads["E05"],crossing["chainage_m"]),6),
                "longitudinal_W3_10_overlap_outside_PC34_buffer_m2":round(e05.Difference(pc).Intersection(path).GetArea(),6),
                "footway_outer_W3_10_overlap_outside_PC34_buffer_m2":round(wk05.Difference(pc).Intersection(path).GetArea(),6),
                "asphalt_W3_10_overlap_outside_PC34_buffer_m2":round(as05.Difference(pc).Intersection(path).GetArea(),6)},
        "independent_formation_area_overlaps_m2":{"raw_J21_E05_E06_overlap":round(e05.Intersection(e06raw).GetArea(),6),
            "returned_J21_E05_E06_overlap":round(e05.Intersection(e06fit).GetArea(),6),
            "E05_with_other_holds":areas(e05),"E06_with_other_holds":areas(e06fit)},
        "C2_E06_return":{"local_offset_m":.55,"transition_s_m":[55.75,65.798],
                          "max_added_heading_deflection_deg":round(extra_slope,5),
                          "P72_area_overlap_m2":round(e06fit.Intersection(guard["P72"]).GetArea(),6),
                          "P72_minimum_clearance_m":round(e06fit.Distance(guard["P72"]),6)},
        "next_design":"One E05/E06/PC34 formation owner. Preserve the P72 park/gate. Fit W3-10 as an explicit horizontally separated corridor or shared same-grade pedestrian-priority path with dropped kerbs; no independent weld. Verify actual return, visibility, clearance, drainage, swept paths and all closures before mount."
    }


if __name__ == "__main__":
    print(json.dumps(run(),indent=2))
