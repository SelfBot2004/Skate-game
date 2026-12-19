"""Audit native South Basin cargo berth and east wharf placements."""
import argparse
import json
from pathlib import Path

from n08_gap_screen import ADVISORY, get, polygon, site, line


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("log", type=Path)
    a = p.parse_args()
    prefix = "EAST_WHARF_GATE "
    rows = [json.loads(s[len(prefix):]) for s in a.log.read_text().splitlines() if s.startswith(prefix)]
    if len(rows) != 1 or rows[0]["errors"]:
        raise ValueError(f"Native gate failed: {rows[0]['errors'] if rows else 'missing'}")
    native = rows[0]
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    land = polygon(plan["land_polygon"])
    reserve = {}
    for item in plan["items"]:
        if item["layer"] in ADVISORY or item["layer"] in {"props", "lighting", "signage"}:
            continue
        g = site(item)
        if g and not g.IsEmpty():
            reserve[item["id"]] = g if g.IsValid() else g.MakeValid()
    for item in overlay["ground_stunt_assembly_register"]:
        reserve[item["id"]+"-actual"] = polygon(item["envelope_polygon_xz"])
        reserve[item["id"]+"-access"] = line(item["access_link_xz"]).Buffer(.29,24)
    for r in traffic["physical_crossing_candidates"]:
        for i,seg in enumerate(r["ends"]):
            reserve[r["id"]+f":{i}"] = line(seg).Buffer(.5,24)

    def envelope(a,b):
        return polygon([(a[0],a[2]),(b[0],a[2]),(b[0],b[2]),(a[0],b[2])])

    measured = {}
    solids = {x["name"]: polygon(x["ring"]) for x in native.pop("solid_footprints")}
    rails = {f"rail_{i}":envelope(lo,hi) for i,(lo,hi) in enumerate(native["rails"],1)}
    for name,g in (solids|rails).items():
        if g.Difference(land).GetArea() > 1e-7:
            raise ValueError(f"Off-land hardware: {name}")
        distance,key=min((g.Distance(v),k) for k,v in reserve.items())
        if distance < .4:
            raise ValueError(f"Registered reserve clearance failed: {name}, {key}, {distance}")
        measured[name]={"nearest_reserve":key,"clearance_m":round(distance,5)}
    for i,(name,g) in enumerate(solids.items()):
        if any(g.Intersects(q) for q in list(solids.values())[i+1:]+list(rails.values())):
            raise ValueError(f"Equipment intrudes into adjacent placements: {name}")
    hull = envelope(*native["vessel_bounds"])
    if hull.Intersects(land) or hull.Difference(reserve["H04"]).GetArea() > 1e-7:
        raise ValueError("Ship intrudes onto shore or outside H04")
    separate = {k:round(hull.Distance(reserve[k]),5) for k in ("G01","G02","G03","G04")}
    if min(separate.values()) < .4:
        raise ValueError("Vessel enters held gangway footprint")
    print(json.dumps({"native":native,"audited_reserves":len(reserve),
        "native_wharf_bounds":measured,"visual_hull_to_held_gangways_m":separate,
        "limits":"No boarding, gangway, shoreline, default scene or original collision changes."},indent=2))


if __name__ == "__main__":
    main()
