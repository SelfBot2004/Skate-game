"""Audit the packed N04 lower bypass against the untouched crack and keeps."""
from fractions import Fraction
import json

from k324_walk_screen import reserve_geometry, physical, hold_shapes, get, footprint_checks
from n04_va_y04_mounted_cut_bound import polygon, union
from n04_va_y04_s81_strict_full_exact import QA, face, cut, boxes, rect, geom_area


def read(name):
    return json.loads((QA/f"n04-va-y04-s81-{name}.json").read_text())


def run():
    draft = read("lower-bypass")
    part = [face([draft["vertices"][i] for i in t]) for t in draft["triangles"]]
    gap = read("lower-gap")
    band = face([gap[k] for k in ("original_shared_a_xyz","t_vertex_xyz","original_shared_b_xyz")])
    protected = {"original_crack": [band], "original_hard": [], "original_caps": []}
    for data in (read("wider-source-native"), read("upper-return-native"), read("lower-catchment-native")):
        for owner, ts in data["native_triangles"].items():
            key = "original_hard" if "Footway" in owner else "original_caps" if "TieInCaps" in owner else None
            if key:
                protected[key].extend(t for tri in ts if geom_area(t:=face(tri)))
    exact = {}
    for k, fs in protected.items():
        pairs = [(a,b) for a in part for b in fs if boxes(rect(a),rect(b))]
        value = sum((geom_area(cut(a,b)) for a,b in pairs),Fraction())
        assert value == 0, (k,value)
        exact[k] = {"candidate_pairs":len(pairs), "exact_overlap_m2":str(value)}
    occupied = union(polygon([[float(v) for v in p] for p in t]) for t in part)
    crack = polygon([[float(v) for v in p] for p in band])
    guards,_,land = reserve_geometry()
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    guards.update({key: row[2] for key,row in hold_shapes(traffic).items()})
    for item in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if item["layer"] in ("paths","roads","skate_routes","parking_access"):
            if (region:=physical(item)) is not None:
                guards[item["id"]] = region
    distances = footprint_checks(occupied,[(k,g,g.GetEnvelope()) for k,g in guards.items()],20)
    assert land.Contains(occupied) and occupied.IsValid() and distances[0][0]>=.40
    assert occupied.Distance(crack)>0 and draft["unowned_macro_rim_m"]==0
    assert draft["float32_degenerate_faces"]==0 and draft["float32_max_2d_gradient_percent"]<=5.3
    return dict(scope="LOWER_BYPASS_PACKED_PROJECTION_ONLY_NOT_FULL_TERRAIN",
                faces=len(part), area_m2=occupied.GetArea(), packed_grade_pct=draft["float32_max_2d_gradient_percent"],
                original_crack_clearance_m=occupied.Distance(crack), guards=len(guards),
                nearest_guard=[distances[0][1],distances[0][0]], exact_protected_overlaps=exact)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
