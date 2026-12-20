"""Locate the recorded east tick-63 downward contact in native Pad triangles."""
import argparse
from hashlib import sha256
from itertools import combinations
import json
from pathlib import Path
import struct

from next_road_spans import line, point, polygon
from e05_pc18_k307_grade_coupon import gradient


def main():
    p = argparse.ArgumentParser(description=__doc__)
    qa = Path("docs/breakwater-docks/qa")
    p.add_argument("--focus", type=Path, default=qa/"j19-focus-telemetry.json")
    p.add_argument("--shallow", type=Path, default=qa/"j19-east-edge-compact-shallow.json")
    p.add_argument("--broad", type=Path, default=qa/"j19-east-edge-compact-broad.json")
    args = p.parse_args()
    data = json.loads(args.focus.read_text())
    compact = json.loads(args.shallow.read_text())
    broad = json.loads(args.broad.read_text())
    lookup = {(c["lateral_m"], c["force_trial"]): c for c in data["cases"]
              if c["arm"] == "east" and c["direction"] == -1}
    stock = [trial for trial in compact if not trial["force_trial"]]
    force = [trial for trial in compact if trial["force_trial"]]
    assert len(stock)==len(force)==3
    def signatures(case):
        return [(row["tick"], row["world"]) for row in case["floor_flags"]]
    assert all(len(signatures(c))==1 and signatures(c)==signatures(lookup[(c["lateral_m"], False)])
               for c in stock)
    broad_force=[c for c in broad if c["force_trial"]]
    assert len(broad_force)==3 and all(c["strict"] and not signatures(c) and not c["wrong_side"]
                                      for c in broad_force)
    assert sum(c["strict"] for c in force)==2 and all(not signatures(c) for c in force)
    compact_down=[(e["tick"], h) for c in force for e in c["solver_events"] for h in e["slides"]
                  if h["normal"][1] < -.9]
    assert len(compact_down)==1
    case, event, hit = next((c, e, s) for c in data["cases"] if c["arm"] == "east"
                            and c["force_trial"] for e in c["solver_events"] for s in e["slides"]
                            if e["tick"] == 63 and s["normal"][1] < -.9)
    assert hit["owner"] == "J19PadCarriageway"
    assert compact_down[0]==(event["tick"],hit)
    path = Path("examples/breakwater_r74/j19_three_arm/j19-three-arm-surface.json")
    raw = path.read_bytes()
    verts = json.loads(raw)["regions"]["Carriageway"]["vertices"]
    f32 = lambda x: struct.unpack("<f", struct.pack("<f", x))[0]
    xz = lambda xyz: (xyz[0], xyz[2])
    xyz = hit["position"]
    q = point(xz(xyz))
    local = {}
    for i in range(len(verts) // 3):
        f = [tuple(map(f32, v)) for v in verts[3*i:3*i+3]]
        if not (min(v[0] for v in f)-.06 < xyz[0] < max(v[0] for v in f)+.06 and
                min(v[2] for v in f)-.06 < xyz[2] < max(v[2] for v in f)+.06):
            continue
        poly = polygon(list(map(xz, f)))
        if poly.Distance(q) < .06:
            local[i] = (f, poly)
    faces = {}
    for i, (f, poly) in local.items():
        dx, dz = gradient(*f)
        faces[i] = {
            "xyz": f, "xz_area_m2": poly.GetArea(),
            "xz_distance_mm": 1e3*poly.Distance(q),
            "y_minus_plane_mm": 1e3*(xyz[1]-f[0][1]-dx*(xyz[0]-f[0][0])-dz*(xyz[2]-f[0][2])),
            "gradients_xz": [dx, dz],
        }
    overlaps = {}
    shared = []
    for (i, (f, a)), (j, (g, b)) in combinations(local.items(), 2):
        ab = a.Intersection(b)
        if ab.GetDimension() == 2 and ab.GetArea() > 0:
            overlaps[f"{i}/{j}"] = ab.GetArea()
        edge = sorted(set(f) & set(g))
        if len(edge) == 2:
            shared.append({"faces": [i,j], "vertices_xyz": edge,
                           "xz_distance_mm": 1e3*line(list(map(xz,edge))).Distance(q)})
    assert not overlaps and set(faces) == {4463,4464,4466}
    assert any(s["faces"] == [4463,4466] and s["xz_distance_mm"] == 0 for s in shared)
    print(json.dumps({"scope":"recorded full-host slide vs native Pad faces within 60mm; not collision-exposed opening or case fix",
                      "terrain_sha256":sha256(raw).hexdigest(),
                      "stock_exact_flag_cases":len(stock), "force_compact_shallow_strict_cases":sum(c["strict"] for c in force),
                      "force_compact_broad_strict_cases":sum(c["strict"] for c in broad_force),
                      "shallow_downward_contact_exact_match":True,
                      "lateral_m":case["lateral_m"], "tick":event["tick"],
                      "native_vertical_ray_face":event["ray_face_index"], "slide":hit,
                      "nearby_faces":faces, "positive_xz_overlaps_m2":overlaps,
                      "shared_edges":shared}, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
