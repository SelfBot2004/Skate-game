#!/usr/bin/env python3
"""Partition actual J08 cut polygons across the reserved N12 corridor."""
import argparse
import json
from pathlib import Path
from osgeo import ogr
from j08_compact_absorb_screen import audit
from j17_preflight import polygon


def report(native):
    if not native.get("native_cut_vertices_xz"):
        raise ValueError("No cut geometry emitted by the mounted test.")
    quads = [polygon(v) for v in native["native_cut_vertices_xz"]]
    if not all(g.IsValid() and g.GetArea() > 0 for g in quads):
        raise ValueError("At least one invalid native cut quad.")
    cuts = ogr.Geometry(ogr.wkbMultiPolygon)
    for quad in quads:
        cuts.AddGeometry(quad)
    union = cuts.UnionCascaded()
    planned_added, planned_hard, guards, n12_existing, land = audit(footprint_only=True)
    shared = union.Intersection(guards["N12"])
    solo = union.Difference(guards["N12"])
    planned_shared = planned_added.Intersection(guards["N12"])
    checks = {
        "valid_topology": all(g.IsValid() for g in (union, shared, solo)),
        "native_cut_ownership_unique": abs(sum(g.GetArea() for g in quads) - union.GetArea()) < 1e-7,
        "full_formation_within_land": land.Contains(union),
        "shared_only_feather_not_hard_asphalt": shared.Intersection(planned_hard).GetArea() < 1e-7,
        "actual_prior_n12_untouched": union.Distance(n12_existing) >= .4,
        # Float32 vertices and raster-spaced queries differ from the fine
        # analytical polyline. Report exact areas; tolerances are conservative.
        "shared_reservation_matches_plan": shared.SymDifference(planned_shared).GetArea() < .01,
        "planned_external_formation_matches_native": planned_added.Difference(union).GetArea() < .01,
    }
    return {
        "checks": checks,
        "shared_n12_geometry": json.loads(shared.ExportToJson()),
        "exclusive_n03_geometry": json.loads(solo.ExportToJson()),
        "native_total_formation_m2": union.GetArea(),
        "native_shared_feather_m2": shared.GetArea(),
        "plan_shared_delta_m2": shared.SymDifference(planned_shared).GetArea(),
        "uncovered_plan_expansion_m2": planned_added.Difference(union).GetArea(),
        "prior_n12_distance_m": union.Distance(n12_existing),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native", type=Path)
    result = report(json.loads(parser.parse_args().native.read_text()))
    print(json.dumps(result, indent=2, sort_keys=True))
    raise SystemExit(not all(result["checks"].values()))
