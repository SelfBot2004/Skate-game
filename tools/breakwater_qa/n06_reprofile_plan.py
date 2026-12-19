"""Check exact N06 compact-road footprints without removing protected route envelopes."""
import json
import math
from pathlib import Path
from next_road_spans import ADVISORY, CAP, CLEAR, footprint_checks, get, line, point, polygon, site
from j17_preflight import authored_at

MANIFEST = Path("examples/breakwater_r74/n06_reprofile/n06_reprofile.json")


def plan():
    survey = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    p = get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    roads = {q["road"]: q for q in traffic["roads"]}
    profiles = {q["id"]: q["stations_m_x_z_y"] for q in survey["road_profiles"]}
    profiles.update({q["id"]: q["stations_m_x_z_y"] for q in overlay["terrain_profile_overrides"]})
    shapes = {}
    for row in p["items"]:
        if row["layer"] not in ADVISORY:
            g = site(row)
            if g and not g.IsEmpty():
                shapes[row["id"]] = g if g.IsValid() else g.MakeValid()
    for row in overlay["ground_stunt_assembly_register"]:
        shapes["R74:" + row["id"]] = polygon(row["envelope_polygon_xz"])
        if len(row["access_link_xz"]) > 1:
            shapes["R74-link:" + row["id"]] = line(row["access_link_xz"]).Buffer(.30, 16)

    def guards(road):
        protected = {i: g for i, g in shapes.items() if i != road}
        for j in traffic["junctions"]:
            protected[j["id"]] = point(j["point_xz"]).Buffer(8.0 if road in j["roads"] else .75, 24)
        for crossing in traffic["physical_crossing_candidates"]:
            for i, segment in enumerate(crossing["ends"]):
                protected[f'{crossing["id"]}:{i+1}'] = line(segment).Buffer(6.0 if crossing["road"] == road else .50, 24)
        return [(name, shape, shape.GetEnvelope()) for name, shape in protected.items()]

    def approach(profile, s):
        a = profile(s - .12)
        b = profile(s + .12)
        dx, dz = b[0] - a[0], b[1] - a[1]
        m = math.hypot(dx, dz)
        return -dz / m, dx / m

    def place(road, begin, end, half, offset=0.0):
        def source(s):
            return authored_at(profiles[road], s)[0]
        def shifted(s):
            x, z = source(s)
            u, v = approach(source, s)
            return x + offset*u, z + offset*v
        lo, hi = [], []
        count = math.ceil((end - begin) / .1)
        for i in range(count + 1):
            s = begin + (end - begin)*i/count
            x, z = shifted(s)
            u, v = approach(shifted, s)
            lo.append((x + half*u, z + half*v))
            hi.append((x - half*u, z - half*v))
        g = polygon(lo + hi[::-1])
        if not g.IsValid():
            raise ValueError(f"Bad surveyed offset: {road} {begin:.2f}–{end:.2f}")
        return g

    prior = [r for name in Path("examples/breakwater_r74/road_batch").glob("*_spans.json")
             for r in json.loads(name.read_text())["spans"]]
    amounts = []
    seams = []
    for row in json.loads(MANIFEST.read_text())["spans"]:
        key = row["road"]
        r = roads[key]
        a, b = row["start_m"]-CAP,row["end_m"]+CAP
        axis_shift = row["survey_offset_m"]
        assert key=="N06" and r["width_m"]==7. and axis_shift==-.75 and row["section"]=="maintenance"
        assert not any(a < g["to_m"] and b > g["from_m"] for g in r["sections"] if g["type"] == "hold"), row
        assert not any(a < old["end_m"]+CAP and b > old["start_m"]-CAP for old in prior if old["road"] == key), row
        nested = r["width_m"]/2+row["compact_formation_extra_m"]
        g = place(key,a,b,nested,axis_shift)
        bspecs = guards(key)
        assert not footprint_checks(g,bspecs,CLEAR), row
        # Verify conservatively that a cap extra 50mm wider than the
        # narrow formation is still clear throughout its depth and travel inset.
        caps = []
        for edge,sign in [(row["start_m"],1),(row["end_m"],-1)]:
            ca,cb=sorted((edge-sign*.06,edge+sign*.95))
            cap=place(key,ca,cb,nested+.05,axis_shift)
            assert not footprint_checks(cap,bspecs,CLEAR), row
            caps.append(footprint_checks(cap,bspecs,3.)[:3])
        assert all(g.Distance(prev)>.40 for prev in seams),row
        seams.append(g)
        amounts.append({**row,"hard_length_m":row["end_m"]-row["start_m"],
                        "formation_s_m":[a,b],"formation_m2":round(g.GetArea(),5),
                        "asphalt_width_m":r["width_m"],"formation_width_m":nested*2,
                        "nearest_plan_reserves":[{"id":i,"clearance_m":round(d,5)}
                                                 for d,i in footprint_checks(g,bspecs,3.)[:5]],
                        "nearest_cap_collar_reserves":[[{"id":i,"clearance_m":round(d,5)}
                                                        for d,i in cap] for cap in caps]})
    # Reproduce why R405 is held and why the N06 lamp needs a separate
    # design (the existing protected lamp and southern ribbon can never
    # both fit next to 7m asphalt in their narrowest cross section).
    blockers = {}
    for road, intervals in {"R405":[(1,8),(8,18),(18,22),(26,34),(38,44),(46,52)],
                            "N06":[(164.75,167.5)]}.items():
        bs = guards(road)
        blockers[road] = [
            {"station_m": [a,b],"blocked_full_asphalt":[i for _,i in footprint_checks(
                place(road,a,b,roads[road]["width_m"]/2),bs,CLEAR)]} for a,b in intervals]
    return {"status":"PLAN_SCREEN_SEPARATE_NATIVE_CHECK_NO_ROUTE_OPENINGS","spans":amounts,
            "new_hard_length_m":sum(q["hard_length_m"] for q in amounts),
            "blocked_nominal_surveys":blockers,
            "limits":["Compact road edges are non-walkable service transitions, not new paths.",
                      "The protected K3-12 and K3-16 routes keep their full existing separation.",
                      "R405 requires a shared J25/R401 solution and PC44/PC45 crossing/access approval."]}


if __name__=="__main__":
    print(json.dumps(plan(),indent=2))
