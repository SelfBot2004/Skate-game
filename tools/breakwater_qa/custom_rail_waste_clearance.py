"""Audit authored WST17 dressing against official R7.4 protected footprints."""
import json
from itertools import combinations
from pathlib import Path

from next_road_spans import ADVISORY, get, line, polygon, rect, registered_buffers, site

LAYOUT = Path("examples/breakwater_r74/custom_rail_waste/placements.json")


def main():
    cfg = json.loads(LAYOUT.read_text())
    host = cfg["host"]
    assert host == "WST17" and len(cfg["placements"]) == 6
    keep = [rect(x) for x in cfg["kept_unoccupied"]]
    protected = {}
    for row in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if row["layer"] not in ADVISORY:
            g = site(row)
            if g is not None and not g.IsEmpty():
                protected[row["id"]] = g if g.IsValid() else g.MakeValid()
            if row["id"] == host:
                assert row["bounds"] == cfg["required_bounds"]
    for group in registered_buffers(get("R7_2_Traffic_and_Detail_Register.json")).values():
        protected.update(group)
    for row in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        protected[row["id"] + "-stunt"] = polygon(row["envelope_polygon_xz"])
        if len(row["access_link_xz"]) > 1:
            protected[row["id"] + "-access"] = line(row["access_link_xz"]).Buffer(.30, 16)
    inset = protected.pop(host).Buffer(-.35)
    evidence = {}
    shapes = {}
    for row in cfg["placements"]:
        x, z = row["xz"]
        sx, _, sz = cfg["types"][row["type"]]["size_xyz"]
        g = rect([x-sx/2, z-sz/2, x+sx/2, z+sz/2])
        key = row["id"]
        assert key not in shapes and inset.Contains(g), key
        a, b, c, d = g.GetEnvelope()
        nearby = []
        for name, r in protected.items():
            mnx, mxx, mnz, mxz = r.GetEnvelope()
            if mnx <= b+12 and mxx >= a-12 and mnz <= d+12 and mxz >= c-12:
                nearby.append((g.Distance(r), name))
        protected_gap, name = min(nearby)
        reserved_gap = min(g.Distance(r) for r in keep)
        assert protected_gap >= .50 and reserved_gap >= .40, (key, protected_gap, reserved_gap)
        evidence[key] = {
            "nearest_protected": name,
            "protected_gap_m": round(protected_gap, 4),
            "clear_strip_gap_m": round(reserved_gap, 4),
            "held_y42_gap_m": round(g.Distance(protected["Y42"]), 4),
            "protected_w404_gap_m": round(g.Distance(protected["W404"]), 4),
            "rl02_gap_m": round(g.Distance(protected["RL02"]), 4),
        }
        shapes[key] = g
    pair_gap = min(a.Distance(b) for a, b in combinations(shapes.values(), 2))
    assert pair_gap >= .15
    print(json.dumps({"scope": "held_wst17_visual_only", "count": len(shapes),
                      "minimum_pair_gap_m": round(pair_gap, 4), "placements": evidence},
                     indent=2))


if __name__ == "__main__":
    main()
