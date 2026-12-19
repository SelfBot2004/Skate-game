"""Check the compact J22 east proof without replacing any nominated crossing."""
import json
import math

from j22_shared_approach import get, plan_shapes, point_on
from next_road_spans import line, point, polygon


def report():
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    overlays = get("R7_4_Integration_and_Stunt_Register.json")
    profile = next(r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]
                   if r["id"] == "R401")
    protected = {k:g for k, _layer, g in plan_shapes(plan) if k not in {"R401", "R402"}}
    for r in overlays["ground_stunt_assembly_register"]:
        protected["R74:"+r["id"]] = polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"]) > 1:
            protected["R74-link:"+r["id"]] = line(r["access_link_xz"]).Buffer(.3,16)
    for c in traffic["physical_crossing_candidates"]:
        for i, segment in enumerate(c["ends"]):
            protected[f'{c["id"]}:{i+1}'] = line(segment).Buffer(6.,24)
    for j in traffic["junctions"]:
        if j["id"] != "J22":
            protected[j["id"]] = point(j["point_xz"]).Buffer(8.,24)

    def strip(start,finish,lower,upper):
        steps=math.ceil((finish-start)/.10)
        edges=[[] for _ in range(2)]
        for i in range(steps+1):
            s=start+(finish-start)*i/steps
            for j,u in enumerate((lower,upper)):
                edges[j].append(point_on(profile,s,u)[0])
        g=polygon(edges[0]+edges[1][::-1])
        assert g.IsValid()
        return g

    def proof(g):
        nearest=sorted((g.Distance(h),i) for i,h in protected.items())
        assert nearest[0][0]>=.40
        return {"projected_m2":round(g.GetArea(),6),
                "nearest":[{"id":i,"clearance_m":round(g.Distance(protected[i]),6)} for _,i in nearest[:8]]}
    for junction in "PC36:1","PC40:1","W404":
        # This is deliberately *not* a surfaced full width T.
        assert junction in protected
    return {"status":"J22_HOLD_EAST_ONLY_GRADE_PROOF_NO_JUNCTION_OPENING",
            "road":"R401", "hard_chainage_m":[101.5,120.75],"formation_chainages_m":[100.25,122.0],
            "existing_staged_collar_standoffs_m":{"south":.25,"north":.50},
            "limited_hard_length_m":19.25,"road_ledger_add_m":0.,"east_asphalt_width_m":3.65,
            "east_footway_width_m":1.80,"reserved_j22_holds_retained":[100.648,116.648],
            "full_formation":proof(strip(100.25,122.,-6.26,.30)),
            "end_caps_support_envelopes":[proof(strip(101.45,102.2,-6.31,.35)),proof(strip(120.05,120.80,-6.31,.35))],
            "excluded_next":["Full two-way through pavement intersects PC36.","R402 west approach crosses both PC36 and PC40.",
                          "No west turn, crossing kerb design, sightline or stock rider approval."]}
if __name__=="__main__":
    print(json.dumps(report(),indent=2))
