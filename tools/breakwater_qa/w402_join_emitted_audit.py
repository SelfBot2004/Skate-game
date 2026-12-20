"""Guard the emitted W402 diagnostic prefix, never authorize a route opening."""
import argparse
import json
from pathlib import Path

from w402_lower_extension_screen import CLEAR, context, footprint_checks, union

BASELINE = Path("docs/breakwater-docks/qa/west-footway-native-footprints.json")

def audit(native, original):
    a, v, _, guards, land = context()
    prior = guards.pop("W402LowerFootway")
    row = native["walk"]["W402LowerFootway"]

    def chainage(point):
        return sum((q-r)*d for q, r, d in zip(point, a, v))

    prefix = [points for points in row["cut"] if sum(map(chainage, points))/len(points) < 10.0]
    assert prefix and row["cut"][:len(prefix)] == prefix
    hard = row["cut"][len(prefix):]
    assert hard == original["walk"]["W402LowerFootway"]["cut"][-len(hard):]
    assert row["caps"] == original["walk"]["W402LowerFootway"]["caps"]
    for key in original["walk"]:
        if key != "W402LowerFootway":
            assert native["walk"][key] == original["walk"][key]
    for key in ("exact_prior_road_cuts", "exact_prior_road_caps"):
        assert native[key] == original[key]
    shape = union(prefix)
    nearest = footprint_checks(shape, [(k,g,g.GetEnvelope()) for k,g in guards.items()], 5)
    assert nearest and nearest[0][0] >= CLEAR and land.Contains(shape)
    return dict(scope="HELD_GEOMETRY_NO_METRES", native_prefix_quads=len(prefix),
                exact_original_hard_cut_quads=len(hard), other_walks_exact=True,
                existing_caps_exact=True, prior_road_cuts_exact=True,
                native_prefix_area_m2=shape.GetArea(),
                prefix_old_envelope_overlap_m2=shape.Intersection(prior).GetArea(),
                guards=len(guards), clearance_m={k:d for d,k in nearest[:8]}, land=True)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native", type=Path)
    args = parser.parse_args()
    print(json.dumps(audit(json.loads(args.native.read_text()), json.loads(BASELINE.read_text())),indent=2))
