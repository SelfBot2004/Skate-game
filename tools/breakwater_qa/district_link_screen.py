"""Read-only screen of gaps in staged N02–N05 roads; does not approve a new link."""
import json
from n08_gap_screen import (
    ADVISORY, authored_at, get, polygon, registered_buffers, site, station_grid, strip,
)
from next_road_spans import line

ROUTES = ("N02", "N03", "N04", "N05")


def clearances(ground, reserves):
    ordered = sorted((g.Distance(ground), name, ground.Intersection(g).GetArea())
                     for name, g in reserves.items())
    return [{"id": name, "distance_m": round(dist, 6), "overlap_m2": round(area, 6)}
            for dist, name, area in ordered[:4]]


def main():
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    survey = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    stage = get("R74_Road_Staging_Public_Handoff.json")
    updated = get("R7_4_Integration_and_Stunt_Register.json")
    profiles = {r["id"]: r["stations_m_x_z_y"]
                for r in survey["road_profiles"] + updated["terrain_profile_overrides"]}
    output = {}
    for road in ROUTES:
        req = next(r for r in traffic["roads"] if r["road"] == road)
        half = req["width_m"]/2
        spans = sorted(tuple(v["s_m"]) for v in stage[road])
        reserve = {}
        for item in plan["items"]:
            if item["id"] == road or item["layer"] in ADVISORY:
                continue
            g = site(item)
            if g is not None and not g.IsEmpty():
                reserve[item["id"]] = g if g.IsValid() else g.MakeValid()
        # VA-Y04 isn't a masterplan item; the native N04 builder explicitly
        # reserves its six-metre frontage corridor from R7.3/R7.4.
        for row in updated["terrain_profile_overrides"]:
            if row["id"] == "VA-Y04":
                reserve[row["id"]] = line([(x,z) for _,x,z,_ in row["stations_m_x_z_y"]]).Buffer(row["width_m"]*.5)
        reserve.update(registered_buffers(traffic).get(road, {}))
        for c in traffic["physical_crossing_candidates"]:
            if c["road"] == road:
                for i, e in enumerate(c["ends"], 1):
                    reserve[f"{c['id']}:raw{i}"] = line(e).Buffer(.50)
        for r in updated["ground_stunt_assembly_register"]:
            reserve[r["id"]+"-actual"] = polygon(r["envelope_polygon_xz"])
            reserve[r["id"]+"-access"] = line(r["access_link_xz"]).Buffer(.29, 24)
        records = []
        for (_, a), (b, _) in zip(spans, spans[1:]):
            if b <= a:
                raise ValueError(f"Overlapping current {road} spans")
            holds = []
            for row in req["sections"]:
                lo,hi = max(a,row["from_m"]), min(b,row["to_m"])
                if row["type"]=="hold" and hi>lo:
                    holds.append([lo,hi])
            base = lambda s: authored_at(profiles[road],s)[0]
            ss = station_grid(a,b,.025)
            formation = half+2.61
            record = {"gap_s":[a,b],"length_m":round(b-a,6),"registered_hold_overlaps_s":holds}
            if not holds:
                record["asphalt"] = clearances(strip(base,ss,-half,half), reserve)
                record["kerbs"] = clearances(strip(base,ss,-half-.16,half+.16),reserve)
                record["dual_formation"] = clearances(strip(base,ss,-formation,formation),reserve)
                if road == "N02" and a == 280:
                    record["illustrative_5m_symmetric_width"] = clearances(strip(base,ss,-5.,5.),reserve)
                if road == "N04" and a == 65:
                    record["existing_asymmetric_formation"] = clearances(strip(base,ss,-3.91,6.11),reserve)
            records.append(record)
        output[road] = {"current_spans_s":spans,"gap_count":len(records),"gaps":records}
    print(json.dumps({
        "status":"PLAN_ONLY_INTER_SPAN_GAPS_NO_JUNCTION_CROSSING_OR_RIDE_APPROVAL",
        "survey_step_m":.025,"roads":output},indent=2))
if __name__ == "__main__":
    main()
