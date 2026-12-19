"""Conservative plan shortlist from the public held-stage ledger; never opens routes."""
import argparse
import json
import math
from pathlib import Path
from osgeo import ogr

from j17_preflight import authored_at, get, line, polygon

TARGET = Path("docs/breakwater-docks/qa/next-road-spans.json")
CAP = 1.25
CLEAR = .40
STEP = .50
MIN_LENGTH = 8.
JUNCTION_BUFFER = 8.
CROSSING_BUFFER = 6.
# 160mm kerb + 1.8m walk + .65m edge tie-in. The narrow alternative
# preserves full asphalt but does not promise a footway on both sides.
LAYOUTS = {"dual_walk":(2.61,2.61), "left_walk":(2.61,.83),"right_walk":(.83,2.61)}
ADVISORY = {"terrain", "land_use", "coverage", "reference", "drainage"}
DOT_RADII = {"lighting": .65,"waste": .8,"props": .8,"crossings": .85}


def point(p):
    g = ogr.Geometry(ogr.wkbPoint)
    g.AddPoint_2D(*p)
    return g


def rect(box):
    a,b,c,d = box
    return polygon([(a,b),(c,b),(c,d),(a,d)])


def site(rec):
    if rec.get("bounds"):
        return rect(rec["bounds"])
    if rec.get("geometry"):
        return ogr.CreateGeometryFromJson(json.dumps(rec["geometry"]))
    detail = rec.get("detail_spec",{})
    if len(detail.get("reservation_xz",[])) == 4:
        return rect(detail["reservation_xz"])
    if len(rec.get("points",[])) >= 2:
        return line(rec["points"]).Buffer(rec.get("width",.25)/2,16)
    if rec.get("point") and rec["layer"] in DOT_RADII:
        return point(rec["point"]).Buffer(DOT_RADII[rec["layer"]],16)
    return None


def geometry(rows,a,b,left_width,right_width,step):
    n = max(1,math.ceil((b-a)/step))
    left,right = [],[]
    for i in range(n+1):
        s = a+(b-a)*i/n
        p,_ = authored_at(rows,s)
        x,_ = authored_at(rows,s-.12)
        y,_ = authored_at(rows,s+.12)
        d = math.dist(x,y)
        if d < 1e-7:
            return None
        normal = (x[1]-y[1])/d,(y[0]-x[0])/d
        left.append(tuple(v+u*left_width for v,u in zip(p,normal)))
        right.append(tuple(v-u*right_width for v,u in zip(p,normal)))
    area = polygon(left+right[::-1])
    return area if area.IsValid() and area.GetArea() > 0 else None


def intervals_complement(span, blockers):
    lo,hi = span
    for a,b in sorted(map(tuple, blockers)):
        if b <= lo or a >= hi:
            continue
        if a > lo:
            yield lo,a
        lo = max(lo,b)
    if lo < hi:
        yield lo,hi


def footprint_checks(g, objects, near):
    a,b,c,d = g.GetEnvelope()
    pairs = []
    for name,item,(x,y,z,w) in objects:
        if x>b+near or y<a-near or z>d+near or w<c-near:
            continue
        dist = g.Distance(item)
        if dist<=near:
            pairs.append((dist,name))
    return sorted(pairs)


def registered_buffers(traffic):
    """Widen only the reservations owned by each candidate road."""
    result = {}
    for rec in traffic["physical_crossing_candidates"]:
        own = result.setdefault(rec["road"], {})
        for i, ends in enumerate(rec["ends"]):
            own[f'{rec["id"]}:{i+1}'] = line(ends).Buffer(CROSSING_BUFFER, 24)
    for rec in traffic["junctions"]:
        g = point(rec["point_xz"]).Buffer(JUNCTION_BUFFER, 24)
        for road in rec["roads"]:
            result.setdefault(road, {})[rec["id"]] = g
    return result


def screen(ledger_override=None, layouts=None, min_length=MIN_LENGTH, preview_exclusions=None, extra_reserves=None):
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    ledger = get("R74_Road_Staging_Public_Handoff.json") if ledger_override is None else ledger_override
    profiles = {r["id"]:r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    profiles.update({r["id"]:r["stations_m_x_z_y"] for r in overlay["terrain_profile_overrides"]})
    spatial = {}
    for rec in plan["items"]:
        if rec["layer"] not in ADVISORY:
            g = site(rec)
            if g is not None and not g.IsEmpty():
                spatial[rec["id"]] = g if g.IsValid() else g.MakeValid()
    for rec in traffic["physical_crossing_candidates"]:
        for i,ends in enumerate(rec["ends"]):
            spatial[f'{rec["id"]}:{i+1}'] = line(ends).Buffer(.50,16)
    for rec in traffic["junctions"]:
        spatial[rec["id"]] = point(rec["point_xz"]).Buffer(.75,16)
    for rec in overlay["ground_stunt_assembly_register"]:
        spatial["R74:"+rec["id"]] = polygon(rec["envelope_polygon_xz"])
        if len(rec["access_link_xz"]) > 1:
            spatial["R74-link:"+rec["id"]] = line(rec["access_link_xz"]).Buffer(.30,16)
    for key,extra in (extra_reserves or {}).items():
        # An override may extend a mapped envelope. Preserve both rather than
        # replacing the old reservation when the two survey registers differ.
        spatial[key] = spatial[key].Union(extra) if key in spatial else extra
    footprint = [(k,v,v.GetEnvelope()) for k,v in spatial.items()]
    buffers = registered_buffers(traffic)
    candidates, bridge = [],[]
    for road in traffic["roads"]:
        id = road["road"]
        profile = profiles[id]
        widened = buffers.get(id, {})
        own = [x for x in footprint if x[0] != id and x[0] not in widened]
        own.extend((key, g, g.GetEnvelope()) for key, g in widened.items())
        width = road["width_m"]/2
        stage = sorted(row["s_m"] for row in ledger.get(id,[]))
        holds = [(x["from_m"],x["to_m"]) for x in road["sections"] if x["type"]=="hold"]
        station_limit = (profile[0][0], min(profile[-1][0],road["length_m"]))
        preview_holds = (preview_exclusions or {}).get(id, [])
        # Diagnose all sufficiently large interspan gaps, including those
        # excluded by chainage holds. This is not a splice/ownership pass.
        for (_,a),(b,_) in zip(stage,stage[1:]):
            if b-a < 6.:
                continue
            blocking = [[x,y] for x,y in holds if a<y and x<b]
            item = dict(road=id, chainage_m=[a,b], length_m=round(b-a,3), register_holds=blocking)
            if not blocking:
                g = geometry(profile,a,b,width+2.61,width+2.61,.10)
                item["dual_walk_conflicts"] = ([name for dist,name in footprint_checks(g,own,CLEAR)]
                                               if g is not None else ["INVALID_SECTION"])
            bridge.append(item)

        for layout,(extra_left,extra_right) in (LAYOUTS if layouts is None else layouts).items():
            for a,b in intervals_complement(station_limit, holds+stage+preview_holds):
                if b-a < min_length + 2*CAP:
                    continue
                n = math.ceil((b-a)/STEP)
                station = [a+(b-a)*j/n for j in range(n+1)]
                good_from = None
                for j in range(n+1):
                    good = False
                    if j<n:
                        g = geometry(profile,station[j],station[j+1],width+extra_left,width+extra_right,.17)
                        good = g is not None and not footprint_checks(g, own, CLEAR)
                    if good and good_from is None:
                        good_from = j
                    elif not good and good_from is not None:
                        # Inset hard surface to preserve terminal integration
                        # space inside the independently screened formation.
                        lo,hi = station[good_from],station[j]
                        s0,s1 = math.ceil((lo+CAP)*4)/4, math.floor((hi-CAP)*4)/4
                        good_from = None
                        if s1-s0 < min_length:
                            continue
                        formation = geometry(profile,s0-CAP,s1+CAP,width+extra_left,width+extra_right,.10)
                        if formation is None:
                            continue
                        nearest = footprint_checks(formation, own, 4.)
                        if nearest and nearest[0][0] < CLEAR:
                            continue
                        candidates.append(dict(road=id, layout=layout, hard_s_m=[s0,s1],
                                               hard_length_m=s1-s0, asphalt_width_m=2*width,
                                               near_reserves=[dict(id=name,clearance_m=round(dist,4))
                                                              for dist,name in nearest[:3]],
                                               formation_m2=round(formation.GetArea(),3)))
    candidates.sort(key=lambda x:(-x["hard_length_m"],x["road"],x["layout"],x["hard_s_m"]))
    return dict(status="PLAN_SHORTLIST_ONLY_ALL_ROUTES_HELD",minimum_screen_clearance_m=CLEAR,
                formation_weld_allowance_m=CAP, screened_features=len(spatial),
                same_road_junction_buffer_m=JUNCTION_BUFFER,
                same_road_crossing_segment_buffer_m=CROSSING_BUFFER,
                roads=len(traffic["roads"]), registered_junctions=len(traffic["junctions"]),
                registered_crossings=len(traffic["physical_crossing_candidates"]),
                ledger_gap_diagnostics=bridge, candidate_windows=candidates,
                limits="Sampled authored-or-survey profile widths. Expanded buffers apply only to registered roads; narrow base reservations on other roads are unchanged. Formation only; physical terminal caps require native audit. Independent plan reservations only: no native cut/collider, kerb, traffic, public opening, ride or drainage acceptance. Left/right are geometric plus/minus offsets in rising chainage; competing windows can overlap; not additive. Unspecified point anchors, in-game collision, parcel overlays and detailed drainage still require site checks.")


if __name__ == "__main__":
    c = argparse.ArgumentParser(description=__doc__)
    c.add_argument("--verify",action="store_true")
    a = c.parse_args()
    result = screen()
    # Keep the complete shortlist but put one machine-readable record
    # on each line, so the checked-in evidence is not thousands of lines.
    windows = result.pop("candidate_windows")
    out = (json.dumps(result,indent=2)[:-2] + ',\n  "candidate_windows": [\n'
           + ",\n".join("    "+json.dumps(x,separators=(",",":")) for x in windows)
           + "\n  ]\n}\n")
    if a.verify and out != TARGET.read_text():
        raise SystemExit("Road shortlist differs")
    print(out,end="")
