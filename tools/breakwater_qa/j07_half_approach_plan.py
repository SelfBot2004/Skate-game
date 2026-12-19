"""Reproduce clearances for the closed J07 N02 half approach."""
import argparse
import json
from pathlib import Path

from j22_shared_approach import get, plan_shapes
from next_road_spans import geometry, line, point, polygon

TARGET = Path("docs/breakwater-docks/qa/j07-half-approach-plan.json")
START, END = 358.25, 374.


def audit():
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    profiles = {r["id"]: r["stations_m_x_z_y"] for r in
                get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    protected = {k:g for k, _, g in plan_shapes(plan) if k not in ("N02", "E02")}
    for row in overlay["ground_stunt_assembly_register"]:
        protected["R74:"+row["id"]] = polygon(row["envelope_polygon_xz"])
        if len(row["access_link_xz"]) > 1:
            protected["R74-link:"+row["id"]] = line(row["access_link_xz"]).Buffer(.3,16)
    for row in traffic["physical_crossing_candidates"]:
        for i, segment in enumerate(row["ends"]):
            protected[f'{row["id"]}:{i+1}'] = line(segment).Buffer(6.,24)
    for row in traffic["junctions"]:
        if row["id"] != "J07":
            protected[row["id"]] = point(row["point_xz"]).Buffer(8.,24)

    def strip(a, b, plus, minus):
        g = geometry(profiles["N02"], a, b, plus, minus, .025)
        assert g and g.IsValid()
        return g

    def proof(g):
        nearest = sorted((g.Distance(h), k) for k,h in protected.items())
        assert nearest[0][0] >= .4, nearest[:6]
        return {"m2":round(g.GetArea(),6), "nearest_m":{k:round(v,6) for v,k in nearest[:10]}}

    # Clip the last 5cm to avoid a degenerate terminal offset. The remaining
    # corridor already establishes positive overlap with the reserves.
    turn = strip(374.,394.,6.26,6.26).Union(geometry(profiles["E02"],147.5,184.102,6.11,6.11,.025))
    assert turn.IsValid()
    conflicts = {}
    for k in ("K3-20","K3-07","K3-06","W3-10","E05","PC03:1","PC35:1"):
        conflicts[k] = round(turn.Intersection(protected[k]).GetArea(),6)
    assert all(conflicts[k]>0. for k in ("PC03:1","PC35:1","K3-20","E05"))
    source = Path("examples/breakwater_r74/road_batch/north_service_phase2.json")
    existing = [r for r in json.loads(source.read_text())["spans"] if r["road"]=="N02"]
    assert len(existing)==2
    standoffs = [START-1.25-(existing[0]["end_m"]+1.25),existing[1]["start_m"]-1.25-(END+1.25)]
    assert min(standoffs)>=.4
    return {"status":"J07_HELD_SOUTH_HALF_N02_APPROACH_ONLY","position_xz":[84,137],
            "road":"N02","hard_chainage_m":[START,END],"formation_chainage_m":[START-1.25,END+1.25],
            "formed_half_approach_m":END-START,"added_road_ledger_m":0.,
            "existing_formation_standoff_m":standoffs,
            "main_formation":proof(strip(START-1.25,END+1.25,.30,6.26)),
            "guard_envelopes":[proof(strip(START+.08,START+.48,.35,6.31)),proof(strip(END-.48,END-.08,.35,6.31))],
            "full_connection_conflicts_m2":conflicts,
            "limit":"No junction or crossing opens. No stock rider, Android, sightline or swept-vehicle approval."}


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    args=p.parse_args()
    result=json.dumps(audit(),indent=2)+"\n"
    if args.verify and TARGET.read_text()!=result:
        raise SystemExit("J07 report differs")
    print(result,end="")
