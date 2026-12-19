"""Independently screen exact Godot N07 endpoint-fit triangles and stops."""
import argparse
import json
from pathlib import Path

from osgeo import ogr
from next_road_spans import CLEAR, footprint_checks, polygon
from road_followup_audit import reserve_geometry

DOCS = Path("docs/breakwater-docks/qa")
SPANS = [[15.75, 16.25], [101.5, 101.99]]


def outline(rings):
    src = ogr.Geometry(ogr.wkbMultiPolygon)
    for ring in rings:
        p = polygon(ring)
        assert p.IsValid() and p.GetArea() > 0
        src.AddGeometry(p)
    g = src.UnionCascaded()
    assert g is not None and g.IsValid() and not g.IsEmpty()
    return g


def verify(report):
    assert report["errors"] == [] and report["exact_outer_cap_rays"] == 20
    assert report["new_s_m"] == SPANS and report["new_m"] == .99
    assert report["other_shapes_exact"] > 1000 and report["protected_pedestrian_witnesses"] == 405
    assert report["asphalt_rays"] == 78 and report["kerb_rays"] == 26
    assert report["max_profile_delta_mm"] <= 3.0
    assert len(report["cap_rings"]) == 2
    live = json.loads((DOCS/"road-link-pass-progress.json").read_text())
    row = next(x for x in live["remaining_by_road"] if x["road"] == "N07")
    for a,b in SPANS:
        assert (any(lo <= a < b <= hi for lo,hi in row["unbuilt_intervals_s_m"])
                or any(r.get("road") == "N07" and r.get("new_s_m") == [a,b]
                       for r in live["counted_rows"]))
    common, buffered, land = reserve_geometry()
    reserve = common | buffered["N07"]
    reserve.pop("N07")
    guarded = [(name,g,g.GetEnvelope()) for name,g in reserve.items()]
    road = outline(report["cut_rings"])
    outputs = {}
    for label,g in (("formation",road),
                    ("pc07_terminal",outline([report["cap_rings"][0]])),
                    ("south_terminal",outline([report["cap_rings"][1]]))):
        assert land.Contains(g)
        if label != "formation":
            # RoadBatchHolds deliberately closes 50 mm past each feather edge.
            assert road.Intersection(g).GetArea() / g.GetArea() >= .97
        risks = footprint_checks(g,guarded,5.)
        assert not risks or risks[0][0] >= CLEAR, (label,risks[:4])
        outputs[label] = dict(area_m2=round(g.GetArea(),6),
                              nearest_m={k:round(d,6) for d,k in risks})
    return dict(scope="Exact native closed N07 tips; no pathway authorization or gameplay change.",
                native_hard_additions_s_m=SPANS, native_increment_m=.99, stations_closed=True,
                footprint_guards_count=len(reserve), buffered_crossing="PC07:1",
                buffered_junction="J14", constrained_features=outputs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native", type=Path)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    value = json.dumps(verify(json.loads(args.native.read_text())), indent=2)+"\n"
    if args.verify and (DOCS/"n07-endcaps-plan.json").read_text() != value:
        raise SystemExit("N07 tip footprint evidence has changed")
    print(value,end="")
