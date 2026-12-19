"""Check proposed east-only chainage and footprints, with optional exact native witness."""
import argparse
import json
import math
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import (ADVISORY, CAP, CLEAR, LAYOUTS, authored_at, geometry, get,
                             footprint_checks, line, point, polygon, rect, registered_buffers, site)

SPEC = Path("examples/breakwater_r74/road_batch/east_spans.json")
SECTIONS = {"left": "left_walk", "right": "right_walk", "dual": "dual_walk"}
PAST = {"E02": [(52., 145., "WST15 opt-in join; entire hard preview excluded")]}


def load(path):
    return json.loads(path.read_text())


def cap(profile, at, wplus, wminus):
    p, _ = authored_at(profile, at)
    p0, _ = authored_at(profile, at-.12)
    p1, _ = authored_at(profile, at+.12)
    d = math.dist(p0,p1)
    forward = [(p1[i]-p0[i])/d for i in range(2)]
    n = [-forward[1],forward[0]]
    return polygon([[p[i]+across*n[i]+along*forward[i] for i in range(2)]
                    for across,along in [(-wminus,-.09),(wplus,-.09),(wplus,.09),(-wminus,.09)]])


def evidence(spans, native=None, prior=None, opt_in=None):
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    master = get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
    raw = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    roads = {x["road"]:x for x in traffic["roads"]}
    profiles = {x["id"]:x["stations_m_x_z_y"] for x in raw["road_profiles"]}
    profiles.update({x["id"]:x["stations_m_x_z_y"] for x in overlay["terrain_profile_overrides"]})
    ledger = get("R74_Road_Staging_Public_Handoff.json")
    base = {}
    for item in master:
        if item["layer"] in ADVISORY:
            continue
        g = site(item)
        if g is not None and not g.IsEmpty():
            base[item["id"]] = g if g.IsValid() else g.MakeValid()
    for row in traffic["junctions"]:
        base[row["id"]] = point(row["point_xz"]).Buffer(.75, 16)
    for row in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(row["ends"]):
            base[f'{row["id"]}:{i+1}'] = line(ends).Buffer(.50, 16)
    for row in overlay["ground_stunt_assembly_register"]:
        base[row["id"]+"-assembly"] = polygon(row["envelope_polygon_xz"])
        base[row["id"]+"-assembly-access"] = line(row["access_link_xz"]).Buffer(.30,16)
    prior_shapes = {}
    if prior is not None:
        prior_shapes.update({"prior:"+k:union(v) for k,v in prior["native_cuts"].items()})
        prior_shapes.update({"prior:"+k:polygon(v) for k,v in prior["caps"].items()})
        prior_shapes.update({"prop:"+k:rect(v) for k,v in prior.get("prop_aabb_xz",{}).items()})
    if opt_in is not None:
        prior_shapes["opt-in:E02-WST15-formation"] = union(opt_in["formation"])
        prior_shapes["opt-in:E02-WST15-caps"] = union(opt_in["caps"])
    records = []
    candidates = {}
    for span in spans:
        key, route = span["id"], span["road"]
        a, b = span["start_m"], span["end_m"]
        w = roads[route]["width_m"]*.5
        u,v = LAYOUTS[SECTIONS[span["section"]]]
        profile = profiles[route]
        if native:
            witness = native[key]
            if witness.get("hard_s_m") != [a,b] or len(witness.get("caps", [])) != 2:
                raise ValueError(f"{key}: native witness does not identify this exact capped span")
            body = union(witness["cut"])
            caps = union(witness["caps"])
        else:
            body = geometry(profile,a-CAP,b+CAP,w+u,w+v,.018)
            caps = cap(profile,a+.19,w+u+.04,w+v+.04).Union(cap(profile,b-.19,w+u+.04,w+v+.04))
        if body is None or not body.IsValid() or caps.IsEmpty():
            raise ValueError(f"{key}: invalid cut or caps")
        candidates[key] = (body, caps)
    for span in spans:
        key, route = span["id"], span["road"]
        a, b = span["start_m"], span["end_m"]
        w = roads[route]["width_m"]*.5
        u,v = LAYOUTS[SECTIONS[span["section"]]]
        body, caps = candidates[key]
        current = dict(base)
        del current[route]
        current.update(registered_buffers(traffic).get(route,{}))
        current.update(prior_shapes)
        for other, (cut, closure) in candidates.items():
            if other != key:
                current["peer:" + other + ":cut"] = cut
                current["peer:" + other + ":caps"] = closure
        past = [(x["s_m"][0],x["s_m"][1],"published") for x in ledger.get(route,[])] + PAST.get(route,[])
        others = [(x["start_m"],x["end_m"],x["id"]) for x in spans if x["id"]!=key and x["road"]==route]
        inherited_gaps = [max(a-y,x-b)-2*CAP for x,y,_ in past+others]
        hold_hits = [(x["from_m"],x["to_m"]) for x in roads[route]["sections"]
                      if x["type"]=="hold" and x["from_m"]<b+CAP and x["to_m"]>a-CAP]
        items = [(k,g,g.GetEnvelope()) for k,g in current.items()]
        dbody = footprint_checks(body, items, 24.)
        dcap = footprint_checks(caps, items, 24.)
        if not dbody or not dcap:
            raise ValueError(f"{key}: no nearby coverage witness")
        clear = min(dbody[0][0], dcap[0][0])
        records.append(dict(id=key, road=route, hard_s_m=[a,b], formation_s_m=[a-CAP,b+CAP],
                            new_hard_m=b-a, section=span["section"], asphalt_m=2*w,
                            footway_m=1.8, formation_width_m=2*w+u+v,
                            formed_m2=round(body.GetArea(),6), screened=len(current),
                            clearance_m=round(clear,6), closest_formation={k:round(d,6) for d,k in dbody[:5]},
                            closest_caps={k:round(d,6) for d,k in dcap[:5]},
                            nearest_prior_or_peer_formation_station_m=min(inherited_gaps, default=None),
                            registered_station_overlaps=hold_hits, prior_intervals_excluded=past,
                            pass_clearance=clear>=CLEAR and not hold_hits and min(inherited_gaps,default=1.)>=.40))
    ready = [x for x in records if x["pass_clearance"]]
    return dict(status="NATIVE_FOOTPRINT_ONLY_ALL_ROUTES_HELD" if native else "PLAN_FOOTPRINT_ONLY_ALL_ROUTES_HELD",
                normal_direction="+ offset is geometrical left in plan convention",
                prior_native_owner_count=0 if not prior else len(prior["native_cuts"]),
                prior_native_cap_count=0 if not prior else len(prior["caps"]),
                prior_native_asset_mesh_count=0 if not prior else len(prior.get("prop_aabb_xz",{})),
                uses_exact_opt_in_e02=opt_in is not None,
                total_hard_surveyed_m=sum(x["new_hard_m"] for x in records),
                passed_hard_surveyed_m=sum(x["new_hard_m"] for x in ready), spans=records)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--native",type=Path)
    p.add_argument("--prior",type=Path)
    p.add_argument("--opt-in-e02",type=Path)
    a=p.parse_args()
    r=evidence(load(SPEC)["spans"], load(a.native) if a.native else None, load(a.prior) if a.prior else None,
               load(a.opt_in_e02) if a.opt_in_e02 else None)
    print(json.dumps(r,indent=2))
    return 0 if all(x["pass_clearance"] for x in r["spans"]) else 1


if __name__=="__main__":
    raise SystemExit(main())
