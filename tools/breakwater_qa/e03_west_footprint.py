#!/usr/bin/env python3
"""Audit the actual surveyed E03, E05, N08 and N01/R401 Godot triangle and terminal footprints."""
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


def audit(shapes, plan, traffic, overlay, mid=False, route="E03", previous_n01=None, n01_south=False, previous_n08=None, n08_join=False, n01_join=False):
    formation, asphalt, caps = (union(shapes[k]) for k in ("formation", "asphalt", "caps"))
    assert all(g.IsValid() and not g.IsEmpty() for g in (formation, asphalt, caps))
    assert formation.GetGeometryName() == "POLYGON"
    assert len(shapes["caps"]) == 2
    if route == "E06":
        assert 309 < formation.GetArea() < 317 and 145 < asphalt.GetArea() < 150
    elif route == "N05":
        assert 256 < formation.GetArea() < 264 and 118 < asphalt.GetArea() < 121
    elif route == "R401":
        assert 532 < formation.GetArea() < 540 and 291 < asphalt.GetArea() < 296
    elif n01_join:
        assert route == "N01" and asphalt.GetGeometryName() == "POLYGON"
        assert 1350 < formation.GetArea() < 1450 and 809 < asphalt.GetArea() < 825
    elif n01_south:
        assert route == "N01" and 300 < formation.GetArea() < 308 and 156 < asphalt.GetArea() < 162
    elif route == "N01" and previous_n01 is not None:
        assert 338 < formation.GetArea() < 345 and 178 < asphalt.GetArea() < 184
    elif route == "N01":
        assert 347 < formation.GetArea() < 355 and 183 < asphalt.GetArea() < 189
    elif n08_join:
        assert route == "N08" and asphalt.GetGeometryName() == "POLYGON"
        assert 665 < formation.GetArea() < 700 and 378 < asphalt.GetArea() < 390
    elif previous_n08 is not None:
        assert route == "N08" and 327 < formation.GetArea() < 333 and 169 < asphalt.GetArea() < 174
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
    if route in {"N01", "R401", "E06", "N05"}:
        result["crossing_junction_clearances_m"] = {key: distance for distance, key in ordered
                                                    if key.startswith("PC") or key.startswith("J")}
    previous = previous_n01 if previous_n01 is not None else previous_n08
    if previous is not None:
        assert route == ("N01" if previous_n01 is not None else "N08") and len(previous["caps"]) == 2
        previous_formation, previous_caps = (union(previous[k]) for k in ("formation", "caps"))
        assert all(g.IsValid() and not g.IsEmpty() for g in (previous_formation, previous_caps))
        previous_separation = min(a.Distance(b) for a in (formation, caps)
                                  for b in (previous_formation, previous_caps))
        result[f"separation_from_prior_{route.lower()}_m"] = previous_separation
    print(json.dumps(result, indent=2))
    return not result["below_040m"] and (previous is None or previous_separation >= .40)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("footprint", type=Path)
    parser.add_argument("register", type=Path)
    fixture = parser.add_mutually_exclusive_group()
    fixture.add_argument("--mid", action="store_true")
    fixture.add_argument("--e05-east", action="store_true")
    fixture.add_argument("--n08-south", action="store_true")
    fixture.add_argument("--n08-join", action="store_true")
    fixture.add_argument("--n08-lower", type=Path, metavar="N08_SOUTH_FOOTPRINT")
    fixture.add_argument("--n01-freight", action="store_true")
    fixture.add_argument("--n01-join", action="store_true")
    fixture.add_argument("--n01-north", type=Path, metavar="PRIOR_N01_FOOTPRINT",
                         help="Audit N01 North and its separation from the first native N01 fixture")
    fixture.add_argument("--n01-south", type=Path, metavar="PRIOR_N01_FOOTPRINT")
    fixture.add_argument("--r401-far", action="store_true")
    fixture.add_argument("--n01-approach", type=Path, metavar="N01_SOUTH_FOOTPRINT")
    fixture.add_argument("--e06-workshop", action="store_true")
    fixture.add_argument("--n05-campus", action="store_true")
    args = parser.parse_args()

    def load(name):
        return json.loads((args.register / name).read_text())

    raise SystemExit(not audit(
        json.loads(args.footprint.read_text()),
        load("Breakwater_Docks_Masterplan_R7_1.json"),
        load("R7_2_Traffic_and_Detail_Register.json"),
        load("R7_4_Integration_and_Stunt_Register.json"), mid=args.mid,
        route=("N01" if args.n01_join or args.n01_freight or args.n01_north or args.n01_south or args.n01_approach else "N08" if args.n08_south or args.n08_lower or args.n08_join
               else "E05" if args.e05_east else "R401" if args.r401_far else "E06" if args.e06_workshop else "N05" if args.n05_campus else "E03"),
        previous_n01=json.loads((args.n01_north or args.n01_south or args.n01_approach).read_text())
        if args.n01_north or args.n01_south or args.n01_approach else None, n01_south=bool(args.n01_south or args.n01_approach),
        previous_n08=json.loads(args.n08_lower.read_text()) if args.n08_lower else None, n08_join=args.n08_join, n01_join=args.n01_join))


if __name__ == "__main__":
    main()
