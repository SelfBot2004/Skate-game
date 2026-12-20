"""Prove complete binary32 XZ lattice feasibility on captured W402 source edges."""
import argparse
import json
import math
from fractions import Fraction as Q
from pathlib import Path

from w402_east_macro_shared_pin_screen import cross, f32, inside, segments, sub, vec
from w402_east_macro_shared_pin_screen import from_xyz, from_xz, precise_x, union


def grid_step(a, b):
    """One normal same-binade axis, including a constant normal coordinate."""
    if not a or not b or (a < 0) != (b < 0):
        raise ValueError("source edge axis crosses zero")
    ea, eb = (math.frexp(abs(float(v)))[1] for v in (a, b))
    if ea != eb or ea < -125 or ea > 128:
        raise ValueError("source edge axis requires a piecewise binary32 lattice")
    if any(Q(f32(v)) != v for v in (a, b)):
        raise ValueError("expected stored binary32 source coordinates")
    return Q(2) ** (ea - 24)


def segment_lattice(edge):
    a, b = edge
    sx, sz = (grid_step(aa, bb) for aa, bb in zip(a, b))
    dx, dz = (int(x / s) for x, s in zip(sub(b, a), (sx, sz)))
    count = math.gcd(dx, dz)
    if not count:
        raise ValueError("degenerate segment")
    return count, (Q(dx, count) * sx, Q(dz, count) * sz)


def nearest_on_edges(query, edges):
    """Intersect the collinear edge intervals, then choose the closest lattice pin."""
    a, b = edges[0]
    count, step = segment_lattice(edges[0])
    axis = int(not step[0])
    lo, hi = 0, count
    for c, d in edges[1:]:
        if any(cross(sub(x, a), step) for x in (c, d)):
            # Noncollinear incident edges have only the already computed query in common.
            exact = all(Q(f32(x)) == x for x in query)
            return (query if exact else None), int(exact), None
        low, high = sorted((x[axis] - a[axis]) / step[axis] for x in (c, d))
        lo, hi = max(lo, math.ceil(low)), min(hi, math.floor(high))
    if lo > hi:
        return None, 0, None
    k = round(sum(x * y for x, y in zip(sub(query, a), step)) / sum(x * x for x in step))
    k = min(hi, max(lo, k))
    pin = tuple(x + k * y for x, y in zip(a, step))
    assert all(Q(f32(v)) == v for v in pin)
    assert all(not cross(sub(pin, c), sub(d, c)) and inside(pin, c, d) for c, d in edges)
    return pin, hi - lo + 1, math.hypot(*step)


def report(capture, mouth):
    cutter = union([from_xz(p) for p in mouth["exact_macro_cut_triangles_xz"]])
    if cutter.GetGeometryCount() != 1:
        raise ValueError("expected single exterior ring in W402 cutter")
    ring = [vec(v[:2]) for v in cutter.GetGeometryRef(0).GetPoints()[:-1]]
    source = {
        tuple(sorted((a, b)))
        for entry in capture["exact_cells"] for face in entry["original_pre_east_output"]
        for a, b in segments([vec(p) for p in from_xyz(face)]) if a != b
    }
    crossings = {}
    source = sorted(source)
    for a, b in segments(ring):
        for c, d in source:
            if any(max(a[i], b[i]) < min(c[i], d[i]) or
                   max(c[i], d[i]) < min(a[i], b[i]) for i in (0, 1)):
                continue
            point = precise_x(a, b, c, d)
            if point is not None:
                crossings.setdefault(point, set()).add((c, d))
    rows = []
    for query, edges in sorted(crossings.items()):
        edges = sorted(edges)
        pin, count, spacing = nearest_on_edges(query, edges)
        rows.append({
            "crossing_xz": list(map(float, query)),
            "source_edge_count": len(edges),
            "representable_points_including_endpoints": count,
            "pin_is_original_endpoint": pin is not None and any(pin in edge for edge in edges),
            "nearest_pin_xz": None if pin is None else list(map(float, pin)),
            "nearest_pin_distance_m": None if pin is None else math.hypot(*sub(pin, query)),
            "collinear_pin_spacing_m": spacing,
        })
    return {"scope": "EXACT_COMPLETE_W402_SAME_BINADE_XZ_LATTICE_NO_SURFACE_CHANGE",
            "source_edges": len(source), "strict_crossing_count": len(rows),
            "crossings": rows}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("capture", type=Path)
    cli.add_argument("mouth", type=Path)
    args = cli.parse_args()
    print(json.dumps(report(json.loads(args.capture.read_text()), json.loads(args.mouth.read_text())), indent=2))
