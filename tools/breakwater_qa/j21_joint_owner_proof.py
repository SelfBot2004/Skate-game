"""Executable hold screen: no mount, no route and zero countable construction."""
import argparse
import json
import math

from pathlib import Path

from j21_shared_grade_preflight import smooth
from east_link_reservations import guards
from n08_gap_screen import authored_at, get, station_grid, strip


def check(geojson=None):
    h = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    t = get("R7_2_Traffic_and_Detail_Register.json")
    profiles = {r["id"]: r["stations_m_x_z_y"] for r in h["road_profiles"]}
    e05 = lambda s: authored_at(profiles["E05"], s)[0]
    e06 = lambda s: authored_at(profiles["E06"], s)[0]

    def shifted(s):
        q = min(s,65.798)
        x,z = e06(q)
        a,b = e06(q-.12),e06(q+.12)
        v = b[0]-a[0],b[1]-a[1]
        d = math.hypot(*v)
        k = .55*(1.-smooth((s-55.75)/(65.798-55.75)))
        return x+k*v[1]/d,z-k*v[0]/d

    g06 = guards("E06",t)
    g05 = guards("E05",t)
    near = ["P72","J21","E05","P72-D","P72-W","W3-10"]
    endpoints = {}
    for end in [55.75,56.0,56.125,56.25,61.75]:
        endpoints[str(end)] = {}
        for tag,lo in [("full_width",-5.36),("legacy_verge",-3.21)]:
            shape = strip(shifted,station_grid(55.75,end+1.25,.025),lo,5.36)
            endpoints[str(end)][tag] = {
                k: [round(shape.Distance(g06[k]),6),round(shape.Intersection(g06[k]).GetArea(),6)]
                for k in near
            }
    survey05 = station_grid(76.874,95.945,.025)
    survey06 = station_grid(55.75,65.798,.025)
    r05 = strip(e05,survey05,-6.11,6.11)
    r06 = strip(shifted,survey06,-3.21,5.36)
    a05 = strip(e05,survey05,-3.5,3.5)
    a06 = strip(shifted,survey06,-2.75,2.75)

    # Partition nominal union once. Outside the true crossing, keep the
    # actual W3-10 strip in its own protected pedestrian allocation,
    # including the longitudinal sliver within the E05 nominal feather.
    fo = r05.Union(r06)
    asphalt = a05.Union(a06)
    walk = g05["W3-10"].Intersection(fo)
    crossing = walk.Intersection(asphalt).Intersection(g05["PC34:1"])
    independent_walk = walk.Difference(crossing)
    drive = asphalt.Difference(walk)
    other = fo.Difference(drive.Union(walk))
    allocation = [crossing,independent_walk,drive,other]
    overlap = max(a.Intersection(b).GetArea() for i,a in enumerate(allocation) for b in allocation[i+1:])
    missing = fo.SymmetricDifference(crossing.Union(independent_walk).Union(drive).Union(other)).GetArea()
    unplanned = walk.Intersection(asphalt).Difference(g05["PC34:1"]).GetArea()
    assert unplanned < .000001 and overlap < .000001 and missing < .000001

    # Identify every other mapped layer touched; the allocation alone does
    # not clear props, junction visibility, levels or additional assets.
    ignored = {"J21","E06","W3-10","PC34:1","X71-037"}
    touched = {k:round(g.Intersection(fo).GetArea(),6) for k,g in g05.items()
               if k not in ignored and g.Intersects(fo) and g.Intersection(fo).GetArea()>.00001}
    result = {
        "status":"HELD_JUNCTION_OVERLAY_PARTITION_ONLY_NO_NATIVE_OR_METRES",
        "ordinary_new_hard_m":0.0,
        "candidate_screen_fields":["distance_m","overlap_m2"],
        "north_e06_candidate_ends_with_standard_feather":endpoints,
        "joint_partition_m2":{"formation":round(fo.GetArea(),6),"carriageway_no_W3_10":round(drive.GetArea(),6),
                              "W3_10_protected_noncarriageway":round(independent_walk.GetArea(),6),
                              "PC34_shared_interface":round(crossing.GetArea(),6),
                              "other_footway_kerb_feather":round(other.GetArea(),6),
                              "unplanned_walk_over_asphalt_outside_PC34":round(unplanned,6),
                              "maximum_pairwise_area_overlap":round(overlap,6),"unallocated_area":round(missing,6)},
        "other_mapped_intersections":touched,
        "next_gates":["Mesh only a single owner after accepted surveyed kerb returns, spot levels and grades.",
                      "Prove P72 gate remains closed and new walking ribbon has continuous accessible approaches.",
                      "Evaluate visibility and swept paths with dockyard fleet before any release."]
    }
    if geojson:
        features = []
        for name, shape in zip(["PC34_shared_interface","W3_10_protected_noncarriageway","carriageway_no_W3_10","other_footway_kerb_feather"],allocation):
            features.append({"type":"Feature","properties":{"design_only":True,"name":name},
                             "geometry":json.loads(shape.ExportToJson())})
        geojson.write_text(json.dumps({"type":"FeatureCollection","features":features},indent=2)+"\n")
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--geometry", type=Path, help="Optional design-only local XZ layers as GeoJSON")
    args = parser.parse_args()
    print(json.dumps(check(args.geometry),indent=2))
