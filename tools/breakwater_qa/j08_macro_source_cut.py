"""Plan J08's scoped macro replacement once per original triangle, not per quad."""
import argparse
import json
import struct
import sys
from pathlib import Path


sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "docs/breakwater-docks/qa"))
from n05_b03_single_face import ogr, poly
from j08_source_face_witness import area, clip_faces


def flatten(tri):
    return [(x, z) for x, _, z in tri]


def f32(n):
    return struct.unpack("<f", struct.pack("<f", n))[0]


def world_float32(tri):
    return [[f32(n) for n in v] for v in tri]


def plan(request, source):
    if request["bounds"] != source["bounds"]:
        raise ValueError("wrong original export window")
    union = ogr.Geometry(ogr.wkbMultiPolygon)
    for quad in request["downstream_cut_quads"]:
        shape = poly(quad)
        if not shape.IsValid() or area(shape) <= 0:
            raise ValueError("bad cutter quad")
        union.AddGeometry(shape)
    cutter = union.UnionCascaded()
    if not cutter.IsValid() or area(cutter) <= 0:
        raise ValueError("bad unified cutter")
    sources, changed = {}, {}
    removed = f32_overlap = 0.
    zero_faces = 0
    for row in source["faces"]:
        oid, face = row["source_triangle"], row["world"]
        if oid in sources or not 0 <= oid < source["source_shape_total_triangles"]:
            raise ValueError("bad original face ordinal")
        projection = poly(flatten(face))
        sources[oid] = projection
        if area(projection.Intersection(cutter)) == 0:
            continue  # Emit no replacement; original local entries must remain verbatim.
        cut = clip_faces([face], cutter)["clipped_faces"][0]
        removed += cut["removed_m2"]
        rendered = []
        for t in cut["triangles"]:
            tri = world_float32(t)
            actual = poly(flatten(tri))
            if not area(actual):
                zero_faces += 1
            else:
                f32_overlap += area(actual.Intersection(cutter))
            rendered.append(tri)
        changed[oid] = dict(original_local=row["local"], triangles_world_float32=rendered)

    witnesses = []
    for witness in request["witnesses"]:
        x, _, z = witness["old"][3]
        pt = ogr.Geometry(ogr.wkbPoint)
        pt.AddPoint_2D(x, z)
        before = [oid for oid, g in sources.items() if g.Intersects(pt)]
        after = [oid for oid in before if oid not in changed]
        for oid, change in changed.items():
            if any(poly(flatten(t)).Intersects(pt) for t in change["triangles_world_float32"]):
                after.append(oid)
        witnesses.append(dict(index=witness["index"], before=before, after=sorted(after),
                              unchanged=[oid for oid in before if oid not in changed]))
    return dict(status="OFFLINE_PLAN_REQUIRES_NATIVE_REPLAY",
                shape_total=source["source_shape_total_triangles"], selected=len(sources),
                cutter_m2=area(cutter), removed_m2=removed, float32_overlap_m2=f32_overlap,
                float32_degenerate_triangles=zero_faces, witnesses=witnesses,
                replacements=changed)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("request", type=Path)
    ap.add_argument("source", type=Path)
    args = ap.parse_args()
    print(json.dumps(plan(json.loads(args.request.read_text()),
                          json.loads(args.source.read_text())), indent=2))
