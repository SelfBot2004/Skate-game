"""Measure the two-sided full-width ramp-1 return to the real s81 portal."""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path

from j17_preflight import polygon
from j19_surface_export import derivative, union
from n04_va_y04_macro_edge import RAMP, ad, delta, normal, xz
from n04_va_y04_mounted_cut_bound import area, tri_faces

OUTPUT = Path("docs/breakwater-docks/qa/n04-va-y04-s81-edge-screen.json")
MUTABLE = ("RightFootway", "RightFeather", "TieInCaps", "MacroFormationCollision")
RUN = (.025, .050, .075, .100, .120, .150, .200, .250, .300, .400, .500, .600)


def round_map(data):
    return {k: round(v, 9) for k, v in sorted(data.items()) if v > 1e-7}


def surface(faces, p):
    found = []
    for owner, face in faces:
        a, b, c = [xz(v) for v in face]
        ax, az = delta(a, b)
        bx, bz = delta(a, c)
        px, pz = delta(a, p)
        det = ax*bz-az*bx
        if abs(det) < 1e-10:
            continue
        u, v = (px*bz-pz*bx)/det, (ax*pz-az*px)/det
        if min(u, v, 1-u-v) >= -1e-8:
            found.append((face[0][1]+u*(face[1][1]-face[0][1])+v*(face[2][1]-face[0][1]), owner))
    return max(found) if found else None


def build(native):
    assert native["scope"] == "ACTUAL_UNCHANGED_HELD_DISTRICT_READ_ONLY" and not native["failures"]
    assert native["locked_gate_native_hits"] == 10 and native["original_held_panel_native_hits"] == 12
    source = native["native_triangles"]
    partitions = {owner: g for owner, facets in source.items() if (g := tri_faces(facets))}
    hard = union(g for owner, g in partitions.items() if not owner.endswith(MUTABLE))
    faces = [(owner, f) for owner, triangles in source.items() for f in triangles]
    rows = json.loads(RAMP.read_text())["ramps"][1]
    start, end = 12, len(rows)-1
    span = sum(math.dist(xz(rows[i][2]),xz(rows[i+1][2])) for i in range(start,end))
    core = polygon([xz(r[0]) for r in rows[start:]]+[xz(r[-1]) for r in rows[start:][::-1]])
    assert core.IsValid()
    overlap = {k: area(g.Intersection(core)) for k, g in partitions.items()}
    assert abs(sum(overlap.values())-area(core)) < .0002
    assert area(core.Intersection(hard)) < 1e-6
    report = []
    for width in RUN:
        blocked_by = defaultdict(float)
        patches = []
        for side, failures in ((0, []), (4, [])):
            points = []
            for i in range(start,end+1):
                r = rows[i]
                a = xz(r[side])
                b = ad(a,normal(delta(xz(r[2]),a)),width)
                h = surface(faces,b)
                points.append((r[side], [b[0],h[0],b[1]]) if h else None)
            for i in range(start,end):
                v, w = points[i-start:i-start+2]
                if not v or not w:
                    failures.append({"rows":[i,i+1],"reason":"missing native support"})
                    continue
                a, b = v
                c, d = w
                f = [(a,c,b),(c,d,b)]
                slope = max(derivative(*tri) for tri in f)
                g = polygon([xz(a),xz(c),xz(d),xz(b)])
                assert g.IsValid() and g.GetArea() > 0.
                patches.append(g)
                if area(g.Intersection(hard)) > 1e-7:
                    for k, native_owner in partitions.items():
                        if not k.endswith(MUTABLE):
                            blocked_by[k] += area(g.Intersection(native_owner))
                    failures.append({"rows":[i,i+1],"reason":"protected hard floor"})
                if slope > 5.3:
                    failures.append({"rows":[i,i+1],"reason":"over 5.3 percent triangle grade","peak_percent":round(slope,6)})
            if failures:
                report.append({"side":side,"width_m":width,"failure_count":len(failures),"first_failures":failures[:3]})
        assert not patches or abs(sum(area(g) for g in patches)-area(union(patches))) < 1e-6
        report.append({"width_m":width,"blocked_by_m2":round_map(blocked_by)})
    # A local width graph tests whether variable feathers can avoid the
    # nearby kerb without relaxing grade. Each edge is two original-grade
    # triangles and must pass both width containment and actual Y.
    variable = {}
    for side in (0,4):
        offsets = [tuple((w, surface(faces, q), q) for w in RUN
                        if (q := ad(xz(r[side]), normal(delta(xz(r[2]),xz(r[side]))), w)))
                   for r in rows[start:]]
        states = {w:[w] for w,h,_p in offsets[0] if h}
        for i, (aa,bb) in enumerate(zip(offsets,offsets[1:]),start):
            next_states = {}
            rejected = defaultdict(int)
            for left_w,left_h,left_p in aa:
                if left_w not in states or not left_h:
                    continue
                for right_w,right_h,right_p in bb:
                    if not right_h or abs(left_w-right_w) > .13:
                        rejected["missing_support_or_width_delta"] += 1
                        continue
                    a,c = rows[i][side],rows[i+1][side]
                    b,d = [left_p[0],left_h[0],left_p[1]],[right_p[0],right_h[0],right_p[1]]
                    q = polygon([xz(a),xz(c),xz(d),xz(b)])
                    if not q.IsValid() or area(q.Intersection(hard)) > 1e-7:
                        rejected["invalid_cell_or_protected_overlap"] += 1
                        continue
                    if max(derivative(a,c,b),derivative(c,d,b)) > 5.3:
                        rejected["grade_over_5_3_percent"] += 1
                        continue
                    candidate = states[left_w]+[right_w]
                    if right_w not in next_states or sum(candidate)<sum(next_states[right_w]):
                        next_states[right_w] = candidate
            if not next_states:
                variable[str(side)] = {"first_unspanned_row_pair":[i,i+1],
                                       "reachable_left_widths_m":sorted(states),
                                       "rejected_pairs":dict(sorted(rejected.items()))}
                break
            states = next_states
        else:
            variable[str(side)] = {"feasible_screen_only_widths_m":min(states.values(),key=sum)}
    row_match = []
    for p in rows[-1]:
        h = surface(faces,xz(p))
        assert h
        row_match.append({"owner":h[1],"old_minus_planned_mm":round((h[0]-p[1])*1000,6)})
    dense_portal = []
    for a,b in zip(rows[-1],rows[-1][1:]):
        for step in range(26):
            p = [x+(y-x)*step/26 for x,y in zip(a,b)]
            h = surface(faces,xz(p))
            assert h and h[1].endswith(("RightFootway", "RightKerb"))
            dense_portal.append(abs((h[0]-p[1])*1000))
    return {"scope":"mounted source clearance and grade screen only; no installation or credit",
            "source_host":native["host"],"ramp":1,"rows":[start,end],"nominal_width_m":1.8,
            "s81_portal_approach_length_m":round(span,9),"footprint_partition_m2":round_map(overlap),
            "interior_portal_samples":len(dense_portal),"portal_max_height_change_mm":round(max(dense_portal),6),
            "portal_row":row_match,"tested_constant_side_feathers":report,
            "variable_width_search_rows":variable,
            "live_locked_gate_hits":10,"outside_panel_hits":12}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("native_export", type=Path)
    parser.add_argument("--verify",action="store_true")
    args = parser.parse_args()
    result = json.dumps(build(json.loads(args.native_export.read_text())),indent=2)+"\n"
    if args.verify:
        assert OUTPUT.read_text() == result
    else:
        OUTPUT.write_text(result)


if __name__ == "__main__":
    main()
