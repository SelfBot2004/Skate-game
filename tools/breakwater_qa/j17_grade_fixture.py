"""Generate a planar, three-datum, closed J17 Godot prototype; no live changes."""
import argparse
import json
import math
from pathlib import Path
from j17_turn_screen import plan_inputs, fillet_pavement

TARGET = Path("examples/breakwater_r74/j17_qa/formation.json")


def build(align_north=False):
    core, works, reserves, _, keep, portals = plan_inputs(align_north)
    surface = fillet_pavement(core, keep, 2.)
    assert surface.GetGeometryName() == "POLYGON" and surface.GetGeometryCount() == 1
    assert surface.IsValid() and surface.Difference(works).GetArea() < 1e-7
    surface = surface.SimplifyPreserveTopology(.0001)
    assert surface.IsValid() and min(surface.Distance(x) for x in reserves.values()) > .34
    ring = [[round(x, 8), round(z, 8)] for x,z in
            json.loads(surface.ExportToJson())["coordinates"][0][:-1]]
    a,b,c = portals.values()
    x,z = a["xz"]
    ay = a["datum_y_m"]
    dx,dz = b["xz"][0]-x, b["xz"][1]-z
    ex,ez = c["xz"][0]-x, c["xz"][1]-z
    dy,ey = b["datum_y_m"]-ay, c["datum_y_m"]-ay
    det = dx*ez-dz*ex
    gx,gz = (dy*ez-ey*dz)/det, (dx*ey-ex*dy)/det
    assert math.hypot(gx,gz) < .02
    return {"status": "QA_ONLY_CLOSED", "fillet_radius_m": 2, "portals": portals,
            "origin_xzy_m": [x,z,ay], "gradient_xz": [gx,gz],
            "area_m2": surface.GetArea(), "outline_xz": ring}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--verify", action="store_true")
    args = cli.parse_args()
    content = json.dumps(build(), indent=2) + '\n'
    if args.verify:
        if TARGET.read_text() != content:
            raise SystemExit("J17 fixture does not reproduce")
    else:
        TARGET.write_text(content)
