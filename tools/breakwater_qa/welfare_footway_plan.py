"""Check W3-03 reserved residential footway segments and unaffected access."""
import json
import math
from next_road_spans import ADVISORY, get, line, point, polygon, rect, site


def screen():
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    owner = next(q for q in plan["items"] if q["id"] == "W3-03")
    protected = {}
    for row in plan["items"]:
        if row["id"] == "W3-03" or row["layer"] in ADVISORY:
            continue
        g = site(row)
        if g and not g.IsEmpty():
            protected[row["id"]] = g if g.IsValid() else g.MakeValid()
    for r in overlay["ground_stunt_assembly_register"]:
        protected["R74:" + r["id"]] = polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"]) > 1:
            protected["R74-link:" + r["id"]] = line(r["access_link_xz"]).Buffer(.3)
    for r in traffic["physical_crossing_candidates"]:
        for i, segment in enumerate(r["ends"]):
            protected[f'{r["id"]}:{i+1}'] = line(segment).Buffer(6.)
    for r in traffic["junctions"]:
        protected[r["id"]] = point(r["point_xz"]).Buffer(8.)
    output = []
    source = line(owner["points"]).Buffer(owner["width"]*.5)
    for name, lo, hi in [("WelfareNorth",34.,59.),("WelfareSouth",69.5,89.)]:
        formed = rect([-151.36, lo, -148.64, hi])
        paved = rect([-151.25, lo, -148.75, hi])
        assert paved.Difference(source).GetArea() < 1e-8
        nearest = sorted((formed.Distance(h), key) for key,h in protected.items())
        assert nearest[0][0] > 1.80
        output.append({"name":name,"world_x_m":-150.,"world_z_m":[lo,hi],
                       "length_m":hi-lo,"asphalt_width_m":None,"concrete_paved_width_m":2.5,
                       "edge_width_each_m":.11,"max_edge_rise_m":.035,
                       "formation_m2":round(formed.GetArea(),4),
                       "near_reserves":[{"id":i,"clearance_m":round(d,6)} for d,i in nearest[:8]]})
    return {"status":"PLAN_CHECK_STANDALONE_W3_03_NO_ROAD_OPENING","audited_shapes":len(protected),
            "spans":output,"new_footway_not_road_m":sum(x["length_m"] for x in output),
            "excluded":["W3-02 shares K3-02/K5-10 and ACC-B15. No duplicate pavement.",
                        "W3-03 breaks at ACC-B06 so its entrance and ground remain intact.",
                        "No dropped kerb crossing or through-route has been certified."]}


if __name__ == "__main__":
    print(json.dumps(screen(),indent=2))
