"""W404 literal source audit; no candidate can be accepted from compact geometry."""
import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
from struct import pack, unpack

from osgeo import ogr
from w404_miter_priority import insert

OWNER = {"W404EastArmFootway": (0, -436.75), "W404WestArmFootway": (2, 96.)}
GROUPS = {"new_deck", "new_kerbs", "new_ties"}


def packed(x):
    return unpack("=f", pack("=f", x))[0]


def face(q):
    rows = tuple(tuple(packed(x) for x in p) for p in q)
    assert len(rows) == 3
    return min(rows, rows[1:] + rows[:1], rows[2:] + rows[:2])


def poly(q):
    ring = ogr.Geometry(ogr.wkbLinearRing)
    for x, _, z in q:
        ring.AddPoint_2D(x, z)
    ring.CloseRings()
    p = ogr.Geometry(ogr.wkbPolygon)
    p.AddGeometry(ring)
    return p


def surface_area(g):
    if g.GetDimension() < 2:
        return 0.
    return g.GetArea()


def coverage(rows):
    group = ogr.Geometry(ogr.wkbMultiPolygon)
    for q in rows:
        p = poly(q)
        if p.GetArea() > 0.0:
            group.AddGeometry(p)
    return group.UnionCascaded() if group.GetGeometryCount() else group


def shape_rows(v):
    return [face(q[1:]) for q in v["faces_world_xyz"]]


def owner_partition(source, candidate):
    original = {int(q[0]): face(q[1:]) for q in source["local_macro_faces"]["faces_world_xyz"]}
    touched = set(candidate["macro_touched_face_ids"])
    assert touched and touched <= original.keys()
    remaining = {}
    for i, q in candidate["retained_macro_nearby"]:
        remaining.setdefault(int(i), []).append(face(q))
    assert remaining.keys() <= original.keys()
    assert all(remaining.get(i) == [q] for i, q in original.items() if i not in touched)
    zone = insert(1.5)
    assert touched == {i for i, q in original.items() if surface_area(poly(q).Intersection(zone)) > 0.}
    prescribed = coverage(original[i] for i in touched).Difference(zone)
    actual_rows = [q for i in touched for q in remaining.get(i, [])]
    actual = coverage(actual_rows)
    union_area = actual.GetArea()
    return {
        "changed_face_ids": sorted(touched),
        "untouched_local_shapes_exact": len(original) - len(touched),
        "retained_macro_missing_m2": prescribed.Difference(actual).GetArea(),
        "retained_macro_extra_m2": actual.Difference(prescribed).GetArea(),
        "retained_macro_border_missing_m": prescribed.Boundary().Difference(actual.Boundary()).Length(),
        "retained_macro_border_extra_m": actual.Boundary().Difference(prescribed.Boundary()).Length(),
        "retained_macro_duplicate_area_m2": sum(poly(q).GetArea() for q in actual_rows) - union_area,
        "in_formation_macro_m2": actual.Intersection(zone).GetArea(),
    }


def screen(source, candidate):
    assert set(candidate["faces"]) == GROUPS
    assert (source["cap_ids"] == candidate["old_cap_ids"]
            and len(set(source["cap_ids"])) == 94)
    assert candidate["old_caps"] == [c for p in source["original_arms"].values() for c in p["caps"]]
    new = [face(q) for rows in candidate["faces"].values() for q in rows]
    new_pins = {p for q in new for p in q}
    exterior = {}
    for arm, (i, end) in OWNER.items():
        old = source["original_arms"][arm]
        exact = {tuple(map(packed, p)) for p in old["retained_terminal_ring_world_xyz"]}
        assert len(exact) == 11 and exact <= new_pins
        hard = [face(q[1:]) for p in old["parts"].values()
                for q in p["exact_terminal_faces_world_xyz"]
                if min(v[i] for v in q[1:]) >= end]
        provided = [face(q) for q in candidate["retained_terminal_faces"][arm]]
        assert Counter(hard) == Counter(provided)
        assert coverage(hard).Intersection(coverage(new)).GetArea() == 0.
        exterior[arm] = {"exact_native_hard_incident_triangles": len(hard), "literal_pins": len(exact)}
    result = owner_partition(source, candidate)
    fill, zone = coverage(new), insert(1.5)
    result.update(join_missing_m2=zone.Difference(fill).GetArea(),
                  join_extra_m2=fill.Difference(zone).GetArea(),
                  join_border_missing_m=zone.Boundary().Difference(fill.Boundary()).Length(),
                  join_border_extra_m=fill.Boundary().Difference(zone.Boundary()).Length())
    result["closed_plan_cap_ids"] = len(source["cap_ids"])
    result["old_interface"] = exterior
    result["scope"] = "compact plan/projected binary32 only; not a full-host acceptance"
    return result


def verify_full(source, candidate, before, after):
    # Full runtime caller must dump these from actual native nodes and never from the candidate JSON.
    # cap_state values contain path/shape type/transforms/layers/masks/disabled and dimensions.
    assert sorted(before["cap_state"]) == source["cap_ids"]
    assert after["cap_state"] == before["cap_state"]
    assert all(not item["disabled"] and item["collision_layer"] == 1 for item in after["cap_state"].values())
    # The caller supplies native point ray results, keyed by this exhaustive fixed station set.
    samples = before["exterior_samples"]
    expected_samples = {f"macro:{int(q[0])}" for q in source["local_macro_faces"]["faces_world_xyz"]
                        if int(q[0]) not in candidate["macro_touched_face_ids"]}
    for arm, (i, end) in OWNER.items():
        for suffix, p in source["original_arms"][arm]["parts"].items():
            expected_samples.update(f"{arm + suffix}:{int(q[0])}"
                                    for q in p["exact_terminal_faces_world_xyz"]
                                    if min(v[i] for v in q[1:]) >= end and poly(face(q[1:])).GetArea() > 0.)
    assert set(samples) == expected_samples and samples == after["exterior_samples"]
    assert all(s["owner"] and s["xyz"] and s["normal_xyz"] for s in samples.values())
    for arm, (axis, edge) in OWNER.items():
        for suffix, part in source["original_arms"][arm]["parts"].items():
            key = arm + suffix
            baseline = shape_rows(before["parts"][key])
            expected_fade = {int(q[0]) for q in part["exact_fade_faces_world_xyz"]}
            assert len(baseline) == part["face_count"]
            assert all(baseline[int(q[0])] == face(q[1:]) for q in part["exact_terminal_faces_world_xyz"])
            assert all(min(p[axis] for p in baseline[i]) <= edge for i in expected_fade)
            assert shape_rows(after["parts"][key]) == [q for i, q in enumerate(baseline) if i not in expected_fade]
    for key in GROUPS:
        assert Counter(shape_rows(after["join_parts"][key])) == Counter(map(face, candidate["faces"][key]))
    # Complete old macro array must be captured; reconstruct only approved per-owner mutations.
    a = shape_rows(before["macro"])
    b = shape_rows(after["macro"])
    assert len(a) == source["local_macro_faces"]["face_count"]
    assert all(a[int(q[0])] == face(q[1:]) for q in source["local_macro_faces"]["faces_world_xyz"])
    allowed = set(candidate["macro_touched_face_ids"])
    ret = {}
    for i, q in candidate["retained_macro_nearby"]:
        if int(i) in allowed:
            ret.setdefault(int(i), []).append(face(q))
    assert Counter(b) == Counter(q for i, q0 in enumerate(a) for q in (ret.get(i, []) if i in allowed else [q0]))
    # Measured closure sweeps cannot be accepted as a declared Boolean alone.
    for controls in [before["closure_sweeps"], after["closure_sweeps"]]:
        for owner in OWNER:
            for suffix in ["StartHold", "EndHold"]:
                key = owner + suffix
                checks = controls[key]
                assert set(checks) == {"inbound", "outbound"}
                for direction in checks.values():
                    assert direction["hit_owner"] == key and 0.0 < direction["safe_fraction"] < 1.0
                    assert direction["proved_open_without_target_in_control"] is True
    return {"old_cap_shapes_exact": len(after["cap_state"]), "full_arm_and_macro_unchanged_faces_exact": True,
            "exterior_witnesses_exact": len(after["exterior_samples"]), "original_panel_directions_blocked": 8}


def main():
    parser = argparse.ArgumentParser()
    for key in ["source", "candidate", "before", "after"]:
        parser.add_argument(*( [key] if key in ("source", "candidate") else ["--" + key]), type=Path)
    args = parser.parse_args()
    data = args.source.read_bytes()
    src, candidate = json.loads(data), json.loads(args.candidate.read_bytes())
    assert sha256(data).hexdigest() == candidate["source_sha256"]
    result = screen(src, candidate)
    if args.before or args.after:
        assert args.before and args.after
        assert all(result[k] == 0. for k in ["retained_macro_missing_m2", "retained_macro_extra_m2",
                                             "retained_macro_border_missing_m", "retained_macro_border_extra_m",
                                             "in_formation_macro_m2", "retained_macro_duplicate_area_m2",
                                             "join_missing_m2", "join_extra_m2",
                                             "join_border_missing_m", "join_border_extra_m"])
        result.update(verify_full(src, candidate, json.loads(args.before.read_bytes()), json.loads(args.after.read_bytes())))
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
