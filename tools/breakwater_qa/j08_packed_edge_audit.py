"""Exact rational Y checks at endpoints of shared emitted XZ segments."""
import json
import sys
from fractions import Fraction as Q
from pathlib import Path

from j08_macro_source_cut import flatten, poly


def segment_parts(g):
    if not g or g.IsEmpty():
        return
    if g.GetGeometryName() == "LINESTRING":
        p = g.GetPoints()
        yield from zip(p, p[1:])
        return
    for i in range(g.GetGeometryCount()):
        yield from segment_parts(g.GetGeometryRef(i))


def plane_height(triangle, position):
    a, b, c = [tuple(map(Q, q)) for q in triangle]
    x, z = map(Q, position)

    def cross(u, v):
        return u[0] * v[1] - u[1] * v[0]

    u = b[0] - a[0], b[2] - a[2]
    v = c[0] - a[0], c[2] - a[2]
    d = x - a[0], z - a[2]
    det = cross(u, v)
    return a[1] + (cross(d, v) * (b[1] - a[1]) + cross(u, d) * (c[1] - a[1])) / det


def outline(rows):
    return [(t, poly(flatten(t)).Boundary()) for t in rows]


def audit(plan):
    soft = outline(plan["soft"])
    groups = {
        "self": soft,
        "upstream": outline(t for p in plan["full"]["upstream"].values() for t in p["retained"]),
        "hard": outline(plan["locked"]),
        "right": outline(plan["right"] + plan["wedges"]),
        "macro": outline(plan["macro"]),
    }
    output = {}
    for name, items in groups.items():
        signature = set()
        pair_segments = 0
        bad = []
        for i, (soft_tri, soft_rim) in enumerate(soft):
            for j, (other_tri, other_rim) in enumerate(items):
                if name == "self" and j <= i:
                    continue
                for a, b in segment_parts(soft_rim.Intersection(other_rim)):
                    if a == b:
                        continue
                    signature.add(tuple(sorted((a, b))))
                    pair_segments += 1
                    delta = [plane_height(soft_tri, p) - plane_height(other_tri, p) for p in (a, b)]
                    if any(delta):
                        bad.append({"soft": i, "other": j, "pins": [a, b], "exact_shift_m": list(map(str, delta)),
                                    "max_mm": 1000 * float(max(map(abs, delta)))})
        output[name] = {
            "pair_segments": pair_segments,
            "unique_segments": len(signature),
            "height_endpoints": pair_segments * 2,
            "all_exact": not bad,
            "differing_segments": len(bad),
            "max_mm": max((x["max_mm"] for x in bad), default=0),
            "largest_discrepancies": sorted(bad, key=lambda x: -x["max_mm"])[:3],
        }
    return output


if __name__ == "__main__":
    print(json.dumps(audit(json.loads(Path(sys.argv[1]).read_text())), indent=2, sort_keys=True))
