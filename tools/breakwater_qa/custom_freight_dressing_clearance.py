"""Verify staged freight against authoritative reservations and prior Y01/Y02 props."""
import json
from pathlib import Path

from next_road_spans import ADVISORY, get, line, polygon, rect, registered_buffers, site
from western_freight_asset_clearance import LAYOUT as OLD, planned_footprint

LAYOUT = Path("examples/breakwater_r74/custom_freight/PLACEMENT.json")


def audit():
    config = json.loads(LAYOUT.read_text())
    prior = json.loads(OLD.read_text())
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    integration = get("R7_4_Integration_and_Stunt_Register.json")
    existing = {
        row["id"]: planned_footprint(row, prior["types"][row["type"]])
        for row in prior["placements"]
    }
    asset_types = {x["id"]: x["asset_type"] for x in get("Breakwater_Docks_R7_Asset_Register.json")["assets"]}
    assert all(spec["register"] in asset_types for spec in config["types"].values())
    assert config["required_yards"] == {x["id"]: x["bounds"] for x in plan["items"] if x["id"] in config["required_yards"]}
    spatial = {}
    for x in plan["items"]:
        if x["layer"] not in ADVISORY:
            g = site(x)
            if g is not None and not g.IsEmpty():
                spatial[x["id"]] = g if g.IsValid() else g.MakeValid()
    for g in registered_buffers(traffic).values():
        spatial.update(g)
    for x in integration["ground_stunt_assembly_register"]:
        spatial[x["id"]+"-stunt"] = polygon(x["envelope_polygon_xz"])
        if len(x["access_link_xz"]) > 1:
            spatial[x["id"]+"-access"] = line(x["access_link_xz"]).Buffer(.30, 16)
    results = {}
    for row in config["placements"]:
        ident, host = row["id"], row["host"]
        assert ident not in existing and ident not in results
        spec = config["types"][row["type"]]
        shape = planned_footprint(row, spec)
        assert spatial[host].Buffer(-.35).Contains(shape), ident
        lane = min(shape.Distance(rect(box)) for box in config["kept_unoccupied"][host])
        near, reserve = min((shape.Distance(g), k) for k, g in spatial.items() if k != host)
        prior_gap, prior_prop = min((shape.Distance(g), k) for k, g in existing.items())
        assert lane >= .25, f"{ident}: {lane=}"
        assert near >= .40, f"{ident}: {near=} {reserve=}"
        assert prior_gap >= .30, f"{ident}: {prior_gap=} {prior_prop=}"
        results[ident] = dict(reserve=reserve, reserve_m=round(near, 5), prior_prop=prior_prop,
                              prior_prop_m=round(prior_gap, 5), kept_lane_m=round(lane, 5))
        existing[ident] = shape
    return dict(status="VISUAL_ONLY_NO_TRAFFIC_OR_ROUTE_APPROVAL", placements=results)


if __name__ == "__main__":
    print(json.dumps(audit(), indent=2))
