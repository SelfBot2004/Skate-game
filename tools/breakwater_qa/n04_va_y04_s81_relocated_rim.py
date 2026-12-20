"""Plan-only rim relocation using the actual exported collision faces."""
import argparse
import json
from pathlib import Path

from j17_preflight import polygon
from j19_surface_export import derivative, union
from n04_va_y04_mounted_cut_bound import area, tri_faces, xz

QA = Path("docs/breakwater-docks/qa")
FEATHER = "N04Arm3RightFeather"
MACRO = "MacroFormationCollision"
LIMIT = 5.3


def build(export):
    assert export["scope"] == "ACTUAL_UNCHANGED_HELD_DISTRICT_READ_ONLY"
    assert not export["failures"]
    assert (export["locked_gate_native_hits"], export["original_held_panel_native_hits"]) == (10, 12)
    source = export["native_triangles"]
    original = tri_faces(json.loads((QA / "n04-va-y04-s81-feather-surface.json").read_text())
                         ["full_2d_graded_triangles"])
    steep = []
    for owner in (FEATHER, MACRO):
        for i, face in enumerate(source[owner]):
            shape = polygon([xz(v) for v in face])
            if area(shape) > 1e-10 and derivative(*face) > LIMIT:
                steep.append(((owner, i), shape))
    export_box = polygon([(-80.95, 220.9), (-79.25, 220.9),
                          (-79.25, 222.65), (-80.95, 222.65)])
    hard_owners = {name: g for name, fs in source.items() if name not in (FEATHER, MACRO)
                   if (g := tri_faces(fs))}
    hard = union(hard_owners.values())
    available = union(tri_faces(source[k]) for k in (FEATHER, MACRO))
    out = []
    for margin in (.005, .015, .025):
        rim = original.Buffer(margin)
        # Include each steep face the perimeter would otherwise traverse in
        # its entirety; repeat because moving the perimeter can touch peers.
        included = []
        while True:
            hits = [(i, shape) for i, shape in steep
                    if i not in included and shape.Distance(rim.Boundary()) < 1e-7]
            if not hits:
                break
            included.extend(i for i, _ in hits)
            rim = union([original, *(s for i, s in steep if i in included)]).Buffer(margin)
            if not export_box.Contains(rim):
                break
        in_bounds = export_box.Contains(rim)
        steep_clearance = min((s.Distance(rim.Boundary()) for _, s in steep), default=None)
        single_ring = rim.GetGeometryName() == "POLYGON" and rim.GetGeometryCount() == 1
        remaining = rim.Difference(available)
        overlap = rim.Intersection(hard)
        out.append(dict(margin_m=margin, included_steep_face_indices=sorted(included),
                        within_export_box=in_bounds, single_ring=single_ring,
                        steep_face_clearance_m=steep_clearance,
                        rim_area_m2=area(rim), unsupported_area_m2=area(remaining),
                        hard_overlap_m2=area(overlap), hard_clearance_m=rim.Distance(hard),
                        hard_overlap_by_owner_m2={k: v for k, g in hard_owners.items()
                                                  if (v := area(rim.Intersection(g))) > 0},
                        eligible_for_native_probing=bool(included) and in_bounds and single_ring
                        and steep_clearance is not None and steep_clearance >= 1e-7
                        and area(remaining)<2e-7
                        and overlap.IsEmpty(),
                        outline=json.loads(rim.ExportToJson())["coordinates"]))
    return dict(scope="PLAN_ONLY_AGAINST_EXPORTED_NATIVE_FACES_NO_COLLISION_EDIT",
                original_grade_limit_percent=LIMIT, native_source_checks=export.get("checks"),
                holds=[10, 12], credit_m=0, trials=out)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("export", type=Path)
    args = p.parse_args()
    print(json.dumps(build(json.loads(args.export.read_text())), separators=(",", ":"), sort_keys=True))
