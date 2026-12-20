"""Audit opt-in climate-isolated weighbridge equipment against frozen Y08 reservations."""
import json
from pathlib import Path

from next_road_spans import ADVISORY, get, line, polygon, rect, registered_buffers, site
from western_freight_asset_clearance import planned_footprint

LAYOUT = Path("examples/breakwater_r74/custom_y08/PLACEMENT.json")


def audit():
    config = json.loads(LAYOUT.read_text())
    master = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    integration = get("R7_4_Integration_and_Stunt_Register.json")
    corrections = get("R7_3_Whole_Map_Corrections.json")
    native_yard = next(x["bounds"] for x in master["items"] if x["id"] == "Y08")
    if config["required_yards"] != {"Y08": native_yard}:
        raise ValueError("authoritative Y08 extents changed")
    if "18m-class" not in corrections["other_corrections"]["Y08"]:
        raise ValueError("Y08 vehicle hold changed")
    if not any(x["id"] == "PC37" and x["status"].startswith("hold")
               for x in traffic["physical_crossing_candidates"]):
        raise ValueError("PC37 status changed")
    reservations = {}
    for x in master["items"]:
        if x["layer"] not in ADVISORY and x["id"] != "Y08":
            shape = site(x)
            if shape is not None and not shape.IsEmpty():
                reservations[x["id"]] = shape if shape.IsValid() else shape.MakeValid()
    for layer in registered_buffers(traffic).values():
        reservations.update(layer)
    for x in integration["ground_stunt_assembly_register"]:
        reservations[x["id"]+"-stunt"] = polygon(x["envelope_polygon_xz"])
        if len(x["access_link_xz"]) > 1:
            reservations[x["id"]+"-access"] = line(x["access_link_xz"]).Buffer(.30, 16)
    local = {
        "Y08UnpoweredScaleLaneAndServiceWalk": rect([-181, 153, -158, 161.52]),
        "Y08IsolatedLampSafePad": rect([-161.35, 161.12, -159.05, 163.32]),
        "Y08SouthHold": rect([-181, 163.76, -158, 164]),
        "Y08WestHold": rect([-181, 153, -180.74, 164]),
        "Y08EastHold": rect([-158.27, 153, -158, 164]),
    }
    if config["kept_unoccupied"]["Y08"] != [
        [-181,153,-158,161.52], [-161.35,161.12,-159.05,163.32],
        [-181,163.76,-158,164], [-181,153,-180.74,164], [-158.27,153,-158,164]
    ]:
        raise ValueError("closure kept clear strips changed")
    result, existing = {}, {}
    for row in config["placements"]:
        ident = row["id"]
        shape = planned_footprint(row, config["types"][row["type"]])
        if ident in existing or not rect(native_yard).Buffer(-.35).Contains(shape):
            raise ValueError(f"{ident}: duplicate/outside native apron")
        plan_dist, plan_id = min((shape.Distance(g), k) for k, g in reservations.items())
        local_dist, local_id = min((shape.Distance(g), k) for k, g in local.items())
        spacing, prior = min(((shape.Distance(g), k) for k, g in existing.items()), default=(999., ""))
        if plan_dist < .40 or local_dist < .25 or spacing < .30:
            raise ValueError(f"{ident}: {plan_id}/{plan_dist}, {local_id}/{local_dist}, {prior}/{spacing}")
        existing[ident] = shape
        result[ident] = dict(plan=plan_id, plan_m=round(plan_dist, 6), keep=local_id,
                             keep_m=round(local_dist, 6), previous=prior,
                             previous_m=round(spacing, 6) if prior else None)
    return dict(status="CLOSED_VISUAL_ONLY_NO_VEHICLE_SWEEP", groups=len(result),
                models=sum(r["count"] for r in config["placements"]), placements=result)


if __name__ == "__main__":
    print(json.dumps(audit(), indent=2))
