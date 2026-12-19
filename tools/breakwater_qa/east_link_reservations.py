"""Independent E-road reservation screens for the closed connection batch."""
import argparse
import json
import math
from pathlib import Path

from e03_west_footprint import union
from n08_gap_screen import InvalidFootprint, authored_at, bell, curve_metrics, get, station_grid, strip
from next_road_spans import ADVISORY, line, polygon, registered_buffers, site


def guards(route, traffic):
    protected = {}
    for item in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if item["id"] == route or item["layer"] in ADVISORY:
            continue
        footprint = site(item)
        if footprint is not None and not footprint.IsEmpty():
            protected[item["id"]] = footprint if footprint.IsValid() else footprint.MakeValid()
    for item in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        protected[item["id"] + "-actual"] = polygon(item["envelope_polygon_xz"])
        protected[item["id"] + "-access"] = line(item["access_link_xz"]).Buffer(.29)
    protected.update(registered_buffers(traffic)[route])
    return protected


def e03(traffic):
    raw = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    row = next(x for x in raw["road_profiles"] if x["id"] == "E03")
    ledger = get("R74_Road_Staging_Public_Handoff.json")["E03"]
    surveyed = sorted(x["s_m"] for x in ledger)
    axis = lambda s: authored_at(row["stations_m_x_z_y"], s)[0]
    t = next(x for x in traffic["roads"] if x["road"] == "E03")
    reservations = guards("E03", traffic)
    gaps = []
    for previous, following in zip(surveyed, surveyed[1:]):
        a,b=previous[1],following[0]
        cut=strip(axis,station_grid(a,b,.025),-t["width_m"]/2,t["width_m"]/2)
        holds = [[x["from_m"],x["to_m"]] for x in t["sections"]
                 if x["type"]=="hold" and x["from_m"]<b and x["to_m"]>a]
        blocked = {}
        for name, shape in reservations.items():
            area = cut.Intersection(shape).GetArea()
            if area>.0001:
                blocked[name] = round(area,6)
        if not holds or not blocked:
            raise ValueError("A gap no longer crosses a held reservation; reassess its disposition")
        gaps.append(dict(gap_s=[a,b],held_sections=holds,asphalt_overlap_m2=dict(sorted(blocked.items()))))
    return gaps


# Must match e02_wst15_join_trial.gd. The native triangle check below
# independently evaluates the generated result, not this spline polygon.
X = (36.274552,-17.3992638,83.2896000054,-50.0363076233,-4.2019421696,9.2563775875)
Z = (24.012512,57.0698832,7.3296000028,-39.0008608012,43.4906783941,-15.1803887957)


def e02_plan(traffic):
    src=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    rows=next(x["stations_m_x_z_y"] for x in src["road_profiles"] if x["id"]=="E02")
    original=lambda s: authored_at(rows,s)[0]
    def reroute(s):
        if not 59<s<119:
            return original(s)
        t=(s-59)/60
        polys=[sum(v*t**i for i,v in enumerate(axis)) for axis in (X,Z)]
        return polys[0]+3*bell(s,59,119)*(1-.5*(2*t-1)),polys[1]
    protected=guards("E02",traffic)
    proposed=strip(reroute,station_grid(50.75,146.25,.025),-6.26,6.26)
    order=sorted((proposed.Distance(g),k) for k,g in protected.items())
    gap_only=strip(original,station_grid(79,96,.025),-3.65,3.65)
    try:
        strip(original,station_grid(79,96,.025),-6.26,6.26)
        stock_formation_valid=True
    except InvalidFootprint:
        stock_formation_valid=False
    return dict(held_historic_gap_s=[79,96],
                raw_gap_asphalt_clearance_m=round(gap_only.Distance(protected["WST15"]),6),
                raw_formation_valid=stock_formation_valid,local_alignment_change_s=[59,119],
                maximum_actual_alignment_shift_m=round(max(math.dist(reroute(s),original(s))
                        for s in station_grid(59,119,.025)),6),
                curve_metrics=curve_metrics(reroute,original,station_grid(59,119,.025)),
                nearest_m={k:round(d,6) for d,k in order[:8]},
                passes_plan=order[0][0]>=.40)


def e02(traffic,path):
    raw=json.loads(path.read_text())
    road, asphalt, caps=[union(raw[k]) for k in ("formation","asphalt","caps")]
    if not all(g.IsValid() and not g.IsEmpty() for g in (road,asphalt,caps)):
        raise ValueError("Invalid native polygon")
    if road.GetGeometryName()!="POLYGON" or asphalt.GetGeometryName()!="POLYGON" or len(raw["caps"])!=2:
        raise ValueError("Separate carriageway pieces or unexpected cap count")
    protected=guards("E02",traffic)
    nearest=sorted((min(road.Distance(g),caps.Distance(g)),k) for k,g in protected.items())
    below=[[round(d,6),k] for d,k in nearest if d<.40]
    return dict(formation_m2=road.GetArea(),asphalt_m2=asphalt.GetArea(),caps=2,
                minimum_clearances_m={k:round(d,6) for d,k in nearest[:12]},
                audited_footprints=len(protected),below_040m=below,passes=not below)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--native",type=Path)
    a=p.parse_args()
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    result=dict(e03_held_gaps=e03(traffic),e02_alignment_plan=e02_plan(traffic))
    if a.native: result["e02_native_trial"]=e02(traffic,a.native)
    print(json.dumps(result,indent=2))
    return 0 if not a.native or result["e02_native_trial"]["passes"] else 1


if __name__=="__main__":
    raise SystemExit(main())
