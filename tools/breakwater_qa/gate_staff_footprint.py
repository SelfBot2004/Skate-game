"""Audit actual world-space model and collision boxes of the gate/staff kit."""
import argparse
import json
from pathlib import Path

from next_road_spans import ADVISORY, get, line, point, polygon, rect, site

TARGET = Path("docs/breakwater-docks/qa/gate-staff-assets.json")
CLEARANCE = .40


def analyze(native):
    if native["errors"] or len(native["groups"]) != 5:
        raise ValueError(f"Native gate/staff build not accepted: {native}")
    spots = {}
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    for row in plan["items"]:
        if row["layer"] not in ADVISORY:
            base = site(row)
            if base is not None and not base.IsEmpty():
                spots[row["id"]] = base if base.IsValid() else base.MakeValid()
    for row in traffic["junctions"]:
        spots[row["id"]] = point(row["point_xz"]).Buffer(8.,24)
    for row in traffic["physical_crossing_candidates"]:
        for i,ends in enumerate(row["ends"]):
            spots[f"{row['id']}-{i+1}"] = line(ends).Buffer(6.,24)
    for row in overlay["ground_stunt_assembly_register"]:
        spots[row["id"]+"-actual"] = polygon(row["envelope_polygon_xz"])
        spots[row["id"]+"-access"] = line(row["access_link_xz"]).Buffer(.29,24)
    result = {}
    for name,values in native["groups"].items():
        bounds = rect(values["bounds_xz"])
        closest = sorted((bounds.Distance(z),k) for k,z in spots.items())
        if not closest or closest[0][0] < CLEARANCE:
            raise ValueError(f"{name} conflicts with fixed sites: {closest[:5]}")
        result[name] = dict(nearest={k:round(d,5) for d,k in closest[:5]})
    return dict(status="OPT_IN_STATIC_MODEL_PREVIEW_NO_ACCESS_CHANGE",
                protected_footprints=len(spots),minimum_clearance_m=CLEARANCE,
                native=native,groups=result,
                limits="Conservative axis-aligned runtime mesh/collision envelopes against mapped roads, paths, stunt envelopes, fixtures and reservations. Not game/device or turn approval.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native_log",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    prefix="GATE_STAFF_QA "
    rows=[json.loads(x[len(prefix):]) for x in a.native_log.read_text().splitlines() if x.startswith(prefix)]
    if len(rows)!=1:
        raise SystemExit("Expected exactly one native gate/staff report")
    out=json.dumps(analyze(rows[0]),indent=2)+"\n"
    if a.verify and TARGET.read_text()!=out:
        raise SystemExit("Gate/staff footprint report changed")
    print(out,end="")


if __name__=="__main__":
    main()
