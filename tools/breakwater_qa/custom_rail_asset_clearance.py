"""Validate the six supplemental held Y41 visual props against existing and reserved geometry."""
import json
from itertools import combinations
from pathlib import Path

from next_road_spans import ADVISORY, get, line, polygon, rect, registered_buffers, site
from rail_platform_asset_clearance import LAYOUT as BASELINE, planned_footprint

LAYOUT = Path("examples/breakwater_r74/custom_rail/placements.json")


def main():
    baseline = json.loads(BASELINE.read_text())
    cfg = json.loads(LAYOUT.read_text())
    host = cfg["host"]
    assert host == "Y41"
    keep = [rect(b) for b in baseline["kept_unoccupied"][host]]
    previous = [planned_footprint(r, baseline["types"][r["type"]])
                for r in baseline["placements"] if r["host"] == host]
    protected = {}
    for row in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if row["layer"] not in ADVISORY:
            g = site(row)
            if g is not None and not g.IsEmpty():
                protected[row["id"]] = g if g.IsValid() else g.MakeValid()
    for buffered in registered_buffers(get("R7_2_Traffic_and_Detail_Register.json")).values():
        protected.update(buffered)
    for row in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        protected[row["id"] + "-stunt"] = polygon(row["envelope_polygon_xz"])
        if len(row["access_link_xz"]) > 1:
            protected[row["id"] + "-access"] = line(row["access_link_xz"]).Buffer(.30, 16)

    own = protected.pop(host).Buffer(-.35)
    new = {}
    evidence = {}
    for row in cfg["placements"]:
        key = row["id"]
        spec = cfg["types"][row["type"]]
        assert key not in new and Path(spec["asset"].removeprefix("res://")).is_file(), key
        g = planned_footprint(row, spec)
        assert own.Contains(g), key
        a, b, c, d = g.GetEnvelope()
        neighbours = []
        for name, r in protected.items():
            x, y, z, w = r.GetEnvelope()
            if x <= b + 15 and y >= a - 15 and z <= d + 15 and w >= c - 15:
                neighbours.append((g.Distance(r), name))
        distance, name = min(neighbours)
        lane = min(g.Distance(r) for r in keep)
        old = min(g.Distance(r) for r in previous)
        assert distance >= .40 and lane >= .25 and old >= .35, (key, distance, lane, old)
        new[key] = g
        evidence[key] = dict(nearest_protected=name, reserve_gap_m=round(distance, 3),
                             no_storage_gap_m=round(lane, 3), legacy_prop_gap_m=round(old, 3))
    minimum_pair = min(a.Distance(b) for a, b in combinations(new.values(), 2))
    assert minimum_pair >= .35
    print(json.dumps(dict(state="HELD_VISUAL_ONLY", host=host, placement_count=len(new),
                          minimum_new_pair_m=round(minimum_pair, 3), placements=evidence), indent=2))


if __name__ == "__main__":
    main()
