#!/usr/bin/env python3
"""Audit the actual surveyed E03, E05, N08 and N01 Godot triangle and terminal footprints."""
import argparse
import json
from pathlib import Path
from osgeo import ogr
from next_road_spans import ADVISORY, line, point, polygon, site


def union(parts):
    geoms = ogr.Geometry(ogr.wkbMultiPolygon)
    for coords in parts:
        shape = polygon(coords)
        if shape.GetArea() > 1e-10:
            geoms.AddGeometry(shape)
    return geoms.UnionCascaded()


def audit(shapes, plan, traffic, overlay, mid=False, route="E03"):
    formation, asphalt, caps = (union(shapes[k]) for k in ("formation", "asphalt", "caps"))
    assert all(g.IsValid() and not g.IsEmpty() for g in (formation, asphalt, caps))
    assert formation.GetGeometryName() == "POLYGON"
    assert len(shapes["caps"]) == 2
    if route == "N01":
        assert 347 < formation.GetArea() < 355 and 183 < asphalt.GetArea() < 189
    elif route == "N08":
        assert 330 < formation.GetArea() < 336 and 171 < asphalt.GetArea() < 176
    elif route == "E05":
        assert 433 < formation.GetArea() < 441 and 230 < asphalt.GetArea() < 236
    elif mid:
        assert 438 < formation.GetArea() < 450 and 233 < asphalt.GetArea() < 240
    else:
        assert 537 < formation.GetArea() < 552 and 291 < asphalt.GetArea() < 302
    guards = {}
    for row in plan["items"]:
        if row["id"] == route or row["layer"] in ADVISORY:
            continue
        shape = site(row)
        if shape is not None:
            guards[row["id"]] = shape
    for row in overlay["ground_stunt_assembly_register"]:
        guards[row["id"] + "-actual"] = polygon(row["envelope_polygon_xz"])
        guards[row["id"] + "-access"] = line(row["access_link_xz"]).Buffer(.29)
    for row in traffic["physical_crossing_candidates"]:
        if row["road"] == route:
            for idx, ends in enumerate(row["ends"]):
                guards[f"{row['id']}-{idx}"] = line(ends).Buffer(6., 24)
    for row in traffic["junctions"]:
        if route in row["roads"]:
            guards[row["id"]] = point(row["point_xz"]).Buffer(8., 24)
    ordered = sorted((min(formation.Distance(g), caps.Distance(g)), key)
                     for key, g in guards.items())
    result = dict(formation_m2=formation.GetArea(), asphalt_m2=asphalt.GetArea(),
                  caps=len(shapes["caps"]), protected_footprints=len(ordered),
                  nearest_m={key: distance for distance, key in ordered[:12]},
                  below_040m=[key for distance, key in ordered if distance < .40])
    if route == "N01":
        result["crossing_junction_clearances_m"] = {key: distance for distance, key in ordered
                                                    if key.startswith("PC") or key.startswith("J")}
    print(json.dumps(result, indent=2))
    return not result["below_040m"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("footprint", type=Path)
    parser.add_argument("register", type=Path)
    fixture = parser.add_mutually_exclusive_group()
    fixture.add_argument("--mid", action="store_true")
    fixture.add_argument("--e05-east", action="store_true")
    fixture.add_argument("--n08-south", action="store_true")
    fixture.add_argument("--n01-freight", action="store_true")
    args = parser.parse_args()

    def load(name):
        return json.loads((args.register / name).read_text())

    raise SystemExit(not audit(
        json.loads(args.footprint.read_text()),
        load("Breakwater_Docks_Masterplan_R7_1.json"),
        load("R7_2_Traffic_and_Detail_Register.json"),
        load("R7_4_Integration_and_Stunt_Register.json"), mid=args.mid,
        route=("N01" if args.n01_freight else "N08" if args.n08_south else "E05" if args.e05_east else "E03")))


if __name__ == "__main__":
    main()
