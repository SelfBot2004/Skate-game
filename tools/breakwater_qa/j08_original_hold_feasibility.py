"""Compute the fixed-cap stop margin from archived native XYZ and stock radius."""
import json
import math
from pathlib import Path
import re

QA=Path("docs/breakwater-docks/qa")
CAP="N03CompactN12ApproachEndHold"
GATE=.200


def run():
    native=json.loads((QA/"j08-independent-baseline-native.json").read_text())
    xyz,yaw,width_height_depth=native["cap_state"][CAP]
    axis=(math.sin(yaw),math.cos(yaw))
    rider=Path("scripts/rider.gd").read_text()
    radius=float(re.search(r"capsule\.radius\s*=\s*([0-9.]+)",rider).group(1))
    assert radius==.24
    row=json.loads((QA/"j08-native-station-seam-row.json").read_text())
    assert row["station_m"]==394.25 and len(row["native"])==15
    trial=json.loads((QA/"j08-native-full-stock-replay.json").read_text())
    runs=[t for t in trial["held_trials"] if t["expected_hold"]==CAP]
    assert len(runs)==6 and all(t["contact"] and t["stopped"] for t in runs)
    projected=[(r["xz"][0]-xyz[0])*axis[0]+(r["xz"][1]-xyz[2])*axis[1] for r in row["native"]]
    assert all(x<0 for x in projected)
    contact=width_height_depth[2]*.5+radius
    margin=[contact-abs(x) for x in projected]
    measured=[t["stop_margin_m"] for t in runs]
    # This is a plane/capsule bound, so the empirical runtime stop may
    # differ slightly due to the native capsule contact margin.
    assert max(margin)<GATE and max(measured)<GATE
    return dict(scope="unchanged original cap and seam; plane/capsule geometry only",
                cap_id=CAP,seam_station_m=row["station_m"],native_pins=len(projected),
                original_cap_center_xyz=xyz,original_cap_yaw_rad=yaw,
                cap_thickness_m=width_height_depth[2],capsule_radius_m=radius,
                normal_contact_offset_m=contact,
                native_seam_to_cap_center_projection_m=[min(map(abs,projected)),max(map(abs,projected))],
                predicted_stock_stop_to_seam_m=[min(margin),max(margin)],
                empirical_stock_stop_to_seam_m=[min(measured),max(measured)],
                required_seam_margin_m=GATE,minimum_predicted_shortfall_m=GATE-max(margin),
                original_cap_cannot_admit_required_margin=True)


if __name__=="__main__":
    print(json.dumps(run(),indent=2,sort_keys=True))
