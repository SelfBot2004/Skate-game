"""N02 missing-link feasibility against both native portals; nothing is emitted."""
import argparse
import json
import math
from pathlib import Path

from n08_gap_screen import authored_at, get, point, polygon, shift, station_grid, strip
from e03_west_footprint import union

WEST, EAST = 281.25, 286.75  # Existing road-cut feathers end 1.25 m beyond each hard portal.
HARD_GAP = (280., 288.)
CLEARANCE = .40


def smooth(t):
    t = max(0., min(1., t))
    return t*t*(3.-2.*t)


def analyze(r):
    t = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    road = next(q for q in t["road_profiles"] if q["id"] == "N02")
    base = lambda s: authored_at(road["stations_m_x_z_y"], s)[0]
    cols = r["columns"]
    for k,owner,n in (("279.75","P75RoadEast","Carriageway"),("288.0","N02East","Carriageway"),
                      ("281.24","P75RoadEast","TieInCaps"),("286.76","N02East","TieInCaps")):
        at = cols[k][4]
        if at.get("owner") != owner+n or at.get("body") != "Collision":
            raise ValueError(f"Unexpected native portal support: {k}, {at}")
    old = {k:union(v) for k,v in r["native_edge_cut_polygons"].items()}
    caps = {k:polygon(q["footprint"]) for k,q in r["caps"].items()}
    if len(caps)!=6 or not all(g.IsValid() for g in [*old.values(),*caps.values()]):
        raise ValueError("Independent N02 caps/owner geometry no longer match")
    lamp = point(r["lamp"]).Buffer(.65,32)
    ss = station_grid(WEST,EAST,.0125)
    def native_portal_edge(key, s):
        expected = base(s)
        segments = []
        for ring in r["native_edge_cut_polygons"][key]:
            for p,q in zip(ring,ring[1:]+ring[:1]):
                mid = tuple((a+b)*.5 for a,b in zip(p,q))
                segments.append((math.dist(mid,expected),p,q))
        distance,p,q = min(segments)
        if distance>.0002 or abs(math.dist(p,q)-12.52)>.001:
            raise ValueError(f"Failed to recover exact transverse edge at {s}: {distance}")
        if math.dist(p,shift(base,s,-6.26))>math.dist(q,shift(base,s,-6.26)):
            p,q=q,p
        return p,q

    portals = [native_portal_edge(key,s) for key,s in (("p75_east",WEST),("n02_east",EAST))]

    def shape(narrow):
        # Opposite side stays full width. Transverse endpoints are the
        # exact native edge vertices, not independently re-sampled points.
        left = [shift(base,s,-6.26) for s in ss]
        right = [shift(base,s,6.26 - narrow*smooth((s-282.8)/1.25)
                       *(1.-smooth((s-285.1)/1.65))) for s in ss]
        (left[0],right[0]),(left[-1],right[-1])=portals
        return polygon(left+right[::-1])
    geometries = {}
    for name,g in (("normal_full_width",shape(0.)),("lamp_side_apron",shape(1.46))):
        if not g.IsValid():
            raise ValueError(f"{name} folded")
        clipped = g.Difference(old["n02_east"].Union(old["p75_east"]))
        if clipped.IsEmpty() or not clipped.IsValid() or clipped.GetGeometryName() != "POLYGON":
            raise ValueError(f"{name} has no single-owner plan partition")
        geometries[name]={
            "projected_area_m2":round(g.GetArea(),7),
            "lamp_clearance_m":round(g.Distance(lamp),7),
            "clipped_projected_area_m2":round(clipped.GetArea(),7),
            "clipped_overlap_m2":{k:round(clipped.Intersection(v).GetArea(),9) for k,v in old.items()},
            "clipped_clearance_passes":clipped.Distance(lamp)>=CLEARANCE,
            "clipped_portal_edge_m":{k:round(clipped.Boundary().Intersection(v.Boundary()).Length(),6)
                                       for k,v in old.items()},
            "old_mesh_owner_overlap_m2":{k:round(g.Intersection(v).GetArea(),8) for k,v in old.items()},
            "native_cap_clearance_m":{k:round(g.Distance(v),7) for k,v in caps.items()},
        }
    face_seam = {}
    for station in ("281.24","286.76","281.26","286.74"):
        face_seam[station] = [{
            "u_m": row["u"],"owner": row["owner"],
            "sample_minus_full_road_mm": round(1000*(row["hit_y"]-row["target_hard_y"]),5),
        } for row in cols[station] if abs(row["u"])<3.66]
    excess = max(abs(q["sample_minus_full_road_mm"]) for edge in ("281.24","286.76") for q in face_seam[edge])
    return {
        "status":"READ_ONLY_NATIVE_PORTAL_SCREEN_BOTH_ORIGINAL_INNER_CAPS_STAY",
        "hard_gap_s":HARD_GAP,"native_feather_to_feather_bracket_s":[WEST,EAST],
        "all_original_cap_stations_s":{k:v["station"] for k,v in r["caps"].items()},
        "sampled_columns":sum(map(len,cols.values())),"proposed_lamp_side_min_formation_half_width_m":4.80,
        "screens":geometries,"existing_portal_floor_vs_unbroken_road":face_seam,
        "max_hard_road_profile_mismatch_at_retained_feather_mm":excess,
        "flat_hard_splice_preserves_native_portal_level":excess<=1.5,
        "limit":"OGR footprints compare the unused 5.5 m between old feathers; a road-grade connector across the full 8 m hard gap must replace the inner feathers and use one terrain owner. No native geometry or access changed."
    }


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("log",type=Path)
    a=p.parse_args()
    prefix="N02_LAMP_PORTALS "
    logs=[x[len(prefix):] for x in a.log.read_text().splitlines() if x.startswith(prefix)]
    if len(logs)!=1:
        raise ValueError("Expected one native portal capture")
    print(json.dumps(analyze(json.loads(logs[0])),indent=2))


if __name__ == "__main__":
    main()
