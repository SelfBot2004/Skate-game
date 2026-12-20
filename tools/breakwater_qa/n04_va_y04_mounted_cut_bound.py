"""Partition the prior N04 candidate against actual unchanged held district faces."""
import argparse
import json
import math
from collections import defaultdict
from pathlib import Path

from j17_preflight import polygon
from j19_surface_export import union

BASE = Path("examples/breakwater_r74")
WALK = BASE / "n04_va_y04_integrated/closed-path-grade.json"
GRADE = BASE / "n04_va_y04/n04-va-y04-grade.json"
RESULT = Path("docs/breakwater-docks/qa/n04-va-y04-mounted-cut-bound.json")


def xz(p):
    return p[0], p[2]


def tri_faces(s):
    p = [polygon(list(map(xz, f))) for f in s]
    return union(q for q in p if q.GetArea() > 1e-10) if p else None


def area(v):
    if v is None or v.IsEmpty():
        return 0.0
    if v.GetGeometryName() in {"POLYGON", "MULTIPOLYGON"}:
        return v.GetArea()
    return sum(area(v.GetGeometryRef(i)) for i in range(v.GetGeometryCount())) if v.GetGeometryName()=="GEOMETRYCOLLECTION" else 0.0


def measure(data):
    assert data["scope"]=="ACTUAL_UNCHANGED_HELD_DISTRICT_READ_ONLY" and not data["failures"]
    assert data["locked_gate_native_hits"]==10 and data["original_held_panel_native_hits"]==12
    plan = json.loads(WALK.read_text())
    ramp = union(polygon([xz(r[0]) for r in q]+[xz(r[-1]) for r in q[::-1]]) for q in plan["ramps"])
    proposed_t = tri_faces(json.loads(GRADE.read_text())["asphalt_triangle_faces"])
    partitions = {name: tri_faces(rows) for name, rows in data["native_triangles"].items()}
    assert partitions["MacroFormationCollision"] and partitions["VA_Y04HeldApproachSurface"]
    def overlap(footprint):
        return {k:round(a,8) for k,v in partitions.items()
                if v is not None and (a:=area(v.Intersection(footprint)))>1e-7}
    edge = defaultdict(list)
    for _ramp, _i, _edge, w, planned, mounted, owner in data["perimeter"]:
        gap = 1000*(mounted[1]-planned[1])
        assert math.isfinite(gap)
        edge[owner,w].append(gap)
    t = overlap(proposed_t)
    r = overlap(ramp)
    replacement = proposed_t.Union(ramp)
    assert replacement.IsValid() and area(proposed_t.Intersection(ramp)) < 1e-5
    exclusive = {}
    mistakes = {}
    for k, original in partitions.items():
        if original is None:
            continue
        if not original.IsValid():
            original = original.MakeValid()
        retained = original.Difference(replacement)
        removal = area(original.Intersection(replacement))
        err = abs(area(original)-area(retained)-removal)
        if err > 1e-7 or area(retained.Intersection(replacement)) > 1e-7:
            mistakes[k] = round(err,10)
        if removal > 1e-7:
            exclusive[k] = round(removal,8)
    assert not mistakes, mistakes
    feather = ramp.Buffer(.12,24).Difference(ramp)
    feather_overlap=overlap(feather)
    # Current exact witness is not authorization to shave a matched legacy
    # running surface. The tiny retained driveway contact is numerical.
    forbidden = [k for k in exclusive if k.endswith(("Carriageway","Kerb")) or k=="WorkshopApronSurface"]
    assert not forbidden, forbidden
    assert exclusive.get("VA_Y04HeldApproachSurface",0.) < .00003
    assert abs(sum(exclusive.values())-area(replacement))<.0002
    assert abs(sum(r.values())-area(ramp))<.0002
    assert abs(sum(t.values())-area(proposed_t))<.0002
    return {
        "scope":"read-only full held district macro/portal partition, not installed",
        "source_host":data["host"],
        "native_geometry_checks_before_export":data["checks"],
        "locked_gate_native_hits":data["locked_gate_native_hits"],
        "unchanged_N04_hold_hits":data["original_held_panel_native_hits"],
        "ramp_plan_area_m2":round(area(ramp),8),
        "t_grade_plan_area_m2":round(area(proposed_t),8),
        "ramp_intersection_by_native_owner_m2":r,
        "t_grade_intersection_by_native_owner_m2":t,
        "exact_combined_owner_trim_bound_m2":exclusive,
        "retained_owner_area_closure_tolerance_m2":1e-7,
        "diagnostic_120mm_perimeter_band_by_native_owner_m2":feather_overlap,
        "old_west_verge_and_feather_previous_exact_trim_m2":10.99693049,
        "ramp_overlap_old_native_end_skirts_m2":round(sum(q for k,q in r.items() if k.endswith("TieInCaps")),8),
        "t_grade_overlap_old_native_end_skirts_m2":round(sum(q for k,q in t.items() if k.endswith("TieInCaps")),8),
        "source_face_counts":{k:len(v) for k,v in data["native_triangles"].items()},
        "existing_height_minus_candidate_edge_mm":[
            {"native_owner":k,"outboard_offset_m":w,"samples":len(d),
             "lowest_mm":round(min(d),6),"highest_mm":round(max(d),6),
             "max_absolute_mm":round(max(map(abs,d)),6)}
            for (k,w),d in sorted(edge.items())],
        "road_path_credited_m":0.,"closures_changed":False,
    }


def main():
    p=argparse.ArgumentParser()
    p.add_argument("native_export",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    evidence=json.dumps(measure(json.loads(a.native_export.read_text())),indent=2)+"\n"
    if a.verify:
        assert RESULT.read_text()==evidence
    else:
        RESULT.write_text(evidence)


if __name__=="__main__":
    main()
