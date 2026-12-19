"""Conservative plan preflight for the separate Pack20 H01 trial."""
import json
from pathlib import Path
from next_road_spans import ADVISORY, get, line, point, polygon, rect, site

BASE = [-263,169,-239,226]
TRIAL = [-258,179,-244,215]
CLEAR = .40

def check():
    p = get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
    t = get("R7_2_Traffic_and_Detail_Register.json")
    r = get("R7_4_Integration_and_Stunt_Register.json")
    if not any(x["id"]=="H01" and x["bounds"]==BASE for x in p):
        raise ValueError("Original H01 parcel no longer matches")
    bounds = rect(TRIAL)
    if not rect(BASE).Contains(bounds):
        raise ValueError("Trial and side bypass escape registered parcel")
    guards = {}
    for x in p:
        if x["id"]=="H01" or x["layer"] in ADVISORY:
            continue
        shape=site(x)
        if shape is not None and not shape.IsEmpty():
            guards[x["id"]]=shape if shape.IsValid() else shape.MakeValid()
    for x in t["junctions"]:
        guards[x["id"]]=point(x["point_xz"]).Buffer(8.,24)
    for x in t["physical_crossing_candidates"]:
        for i,e in enumerate(x["ends"]):
            guards[f"{x['id']}:{i}"]=line(e).Buffer(6.,24)
    for x in r["ground_stunt_assembly_register"]:
        guards[x["id"]]=polygon(x["envelope_polygon_xz"])
        guards[x["id"]+"-link"]=line(x["access_link_xz"]).Buffer(.30,16)
    distances=sorted((bounds.Distance(g),k) for k,g in guards.items())
    if not distances or distances[0][0] < CLEAR:
        raise ValueError("H01 design envelope intersects a protected reservation")
    module=json.loads(Path("art/bd04/skate_assets/h01_quarter/module.json").read_text())
    size=[round(b-a,6) for a,b in zip(*module["bounds_blender_xyz_m"])]
    assert size[0] == 13.665 and size[1] == 12.05 and module["collider_triangles"] == 1800
    return dict(status="CLOSED_PLAN_ENVELOPE_ONLY", parcel_xz_m=BASE, trial_xz_m=TRIAL,
                frame_blender_sizes_m=size, nearest_reserves_m={k:round(d,6) for d,k in distances[:15]},
                minimum_clearance_m=CLEAR, reserves_checked=len(guards),
                note="No public venue opening, external approach approval, or replacement of planned H01 12 m by 18 m quarter.")

if __name__=="__main__":
    print(json.dumps(check(),indent=2))
