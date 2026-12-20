"""Classify exact native emitted road triangles against immutable macro witnesses."""
import argparse
import json
from pathlib import Path

from j08_macro_source_cut import area, flatten, ogr, poly


def run(source, plan, emitted):
    needed = sorted({i for w in plan["witnesses"] for i in w["before"]})
    parts = {}
    for key, triangles in sorted(emitted.items()):
        union = ogr.Geometry(ogr.wkbMultiPolygon)
        for t in triangles:
            g = poly(t)
            if area(g) > 0:
                if not g.IsValid():
                    raise ValueError(f"invalid {key} mesh triangle")
                union.AddGeometry(g)
        parts[key] = union.UnionCascaded() if union.GetGeometryCount() else union
    if parts["Carriageway"].IsEmpty():
        raise ValueError("native hard carriageway not emitted")
    return {"overlap_m2_by_source_and_part": {
        str(f["source_triangle"]): {
            name: area(poly(flatten(f["world"])).Intersection(g)) if not g.IsEmpty() else 0.
            for name, g in parts.items()
        }
        for f in source["faces"] if f["source_triangle"] in needed
    }, "native_triangles_by_part": {k: len(v) for k, v in sorted(emitted.items())}}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("source","plan","emitted"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    print(json.dumps(run(*(json.loads(getattr(args, name).read_text())
                           for name in ("source","plan","emitted"))), indent=2))
