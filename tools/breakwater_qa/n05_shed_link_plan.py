"""Check native N05 shed link formation and physical cap outlines against the plan."""
import argparse
import json
from pathlib import Path

from osgeo import ogr

from e03_west_footprint import union
from next_road_spans import footprint_checks, polygon
from road_followup_audit import reserve_geometry


def check(log):
    prefix = "N05_SHED_CUTS "
    exact = json.loads(next(line[len(prefix):] for line in log.read_text().splitlines() if line.startswith(prefix)))
    if exact["rejected"] or not exact["cuts"] or len(exact["caps"]) != 2:
        raise ValueError("No usable native formation and two terminal footprints")
    common, widened, land = reserve_geometry()
    reserves = common.copy()
    reserves.update(widened["N05"])
    reserves.pop("N05")
    guard_list = [(key, g, g.GetEnvelope()) for key, g in reserves.items()]
    geometry_witnesses = json.loads(Path(
        "examples/breakwater_r74/n05_shed_link/protected_witnesses.json"
    ).read_text())
    counts = {}
    for zone in ["W6-B04", "ACC-B04"]:
        points = geometry_witnesses[zone]
        counts[zone] = len(points)
        if len({tuple(xy) for xy in points}) != len(points) or len(points) < 300:
            raise ValueError(f"Invalid witness coverage for {zone}")
        for x, z in points:
            point = ogr.Geometry(ogr.wkbPoint)
            point.AddPoint_2D(x, z)
            if not reserves[zone].Contains(point):
                raise ValueError(f"Witness ({x}, {z}) outside {zone}")
    formation = union(exact["cuts"])
    control_class = {"attempted": 75, "N05_formation": 0, "W6-B04": 0, "ACC-B04": 0}
    for i in range(control_class["attempted"]):
        sample = ogr.Geometry(ogr.wkbPoint)
        sample.AddPoint_2D(-176.6 + .25*i, -32.75)
        for zone, geom in [("N05_formation", formation)] + [(name, reserves[name]) for name in ["W6-B04", "ACC-B04"]]:
            control_class[zone] += int(bool(geom.Contains(sample)))
    if [control_class[name] for name in ["N05_formation", "W6-B04", "ACC-B04"]] != [72, 0, 0]:
        raise ValueError(f"Original broad diagnostic strip classification changed: {control_class}")
    checks = {}
    for key, polygon_shape in [("formation", formation)] + [
        (f"cap_{index+1}", polygon(ring)) for index, ring in enumerate(exact["caps"])
    ]:
        if not polygon_shape.IsValid() or polygon_shape.GetGeometryName() != "POLYGON" or not land.Contains(polygon_shape):
            raise ValueError(f"{key} is invalid or outside land")
        near = footprint_checks(polygon_shape, guard_list, 8.)
        if not near or near[0][0] < .40:
            raise ValueError(f"{key} infringes a reserve: {near}")
        checks[key] = {"area_m2": round(polygon_shape.GetArea(), 6),
                       "nearest_m": {key: round(d, 6) for d, key in near}}
    return {"scope": "Opt-in capped preview, no protected access opens",
            "bridge_s_m": [166.25, 169.], "survey_chainage_m": 2.75,
            "joined_s_m": [160.75, 177.], "asphalt_width_m": 5.5,
            "screened_reserves": len(guard_list), "interior_witnesses": counts,
            "superseded_z_minus_32_75_broad_control_classification": control_class, "checks": checks}


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("godot_log", type=Path)
    print(json.dumps(check(p.parse_args().godot_log), indent=2))
