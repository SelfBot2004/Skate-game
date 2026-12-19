"""Reproducible plan-only junction/crossing dependency and readiness inventory."""
import argparse
import itertools
import json
import math
from pathlib import Path

from j17_preflight import authored_at, get, line
from next_road_spans import ADVISORY, CROSSING_BUFFER, JUNCTION_BUFFER, point, site

TARGET = Path("docs/breakwater-docks/qa/junction-crossing-dependencies.json")
DEFAULT_STEP = .10


def rounded(x):
    return round(x, 4)


def project(polyline, p):
    best = None
    for (s, a), (env, b) in zip(polyline, polyline[1:]):
        v = b[0]-a[0], b[1]-a[1]
        n = v[0]**2+v[1]**2
        if not n:
            continue
        t = min(1., max(0., ((p[0]-a[0])*v[0]+(p[1]-a[1])*v[1])/n))
        best = min(best or (math.inf, 0.), (math.dist(p,(a[0]+t*v[0],a[1]+t*v[1])), s+(env-s)*t))
    if best is None:
        raise ValueError("No usable survey segments")
    return best


def mesh(rows, step):
    pins = []
    for a, b in zip(rows, rows[1:]):
        pieces = math.ceil((b[0]-a[0])/step)
        pins.extend(a[0]+(b[0]-a[0])*i/pieces for i in range(pieces))
    pins.append(rows[-1][0])
    return [(s, authored_at(rows,s)[0]) for s in pins]


def geometry(reg):
    recs = {}
    for row in reg["junctions"]:
        recs[row["id"]] = (row, set(row["roads"]), point(row["point_xz"]).Buffer(JUNCTION_BUFFER,24))
    for row in reg["physical_crossing_candidates"]:
        arms = [line(ends).Buffer(CROSSING_BUFFER,24) for ends in row["ends"]]
        if not arms:
            raise ValueError(f"{row['id']} missing crossing ribbon")
        g = arms[0]
        for a in arms[1:]:
            g = g.Union(a)
        if row["id"] in recs:
            raise ValueError(f"Duplicate hold ID {row['id']}")
        recs[row["id"]] = (row,{row["road"]},g)
    return recs


def classify(a,b,common):
    if not common:
        return "adjacent_reserves_distinct_roads"
    if a.startswith("PC") and b.startswith("PC"):
        return "same_road_crossing_cluster"
    if b.startswith("PC"):
        return "junction_and_crossing_on_common_road"
    return "same_road_junction_cluster"


def components(nodes, edges):
    groups = {node:{node} for node in nodes}
    for a,b in edges:
        union = groups[a] | groups[b]
        for n in union:
            groups[n] = union
    return sorted({tuple(sorted(g)) for g in groups.values()})


def plan_shapes(plan):
    for row in plan["items"]:
        if row["layer"] in ADVISORY:
            continue
        g = site(row)
        if g is None or g.IsEmpty():
            continue
        if not g.IsValid():
            g = g.MakeValid()
        yield row["id"],row["layer"],g


def overlapping_sites(reserve, roads, plan):
    rows = []
    ax,bx,az,bz = reserve.GetEnvelope()
    for key, layer, g in plan:
        if key in roads:
            continue
        cx,dx,cz,dz = g.GetEnvelope()
        if bx<=cx or dx<=ax or bz<=cz or dz<=az or not reserve.Intersects(g):
            continue
        intersection = reserve.Intersection(g)
        if intersection.GetDimension() != 2:
            continue
        a = intersection.GetArea()
        if a>1e-6:
            rows.append(dict(id=key,layer=layer,reserve_overlap_m2=rounded(a)))
    return sorted(rows,key=lambda x:(-x["reserve_overlap_m2"],x["id"]))


def analyze(steps=DEFAULT_STEP):
    reg = get("R7_2_Traffic_and_Detail_Register.json")
    terrain = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    staging = get("R74_Road_Staging_Public_Handoff.json")
    profiles = {x["id"]:x["stations_m_x_z_y"] for x in terrain["road_profiles"]}
    overrides = {x["id"]:x["stations_m_x_z_y"] for x in overlay["terrain_profile_overrides"]}
    profiles.update(overrides)
    tracks = {k:mesh(p,steps) for k,p in profiles.items()}
    sections = {r["road"]:[(x["from_m"],x["to_m"]) for x in r["sections"]
                           if x["type"]=="hold"] for r in reg["roads"]}
    recs = geometry(reg)
    fixed_plan = list(plan_shapes(get("Breakwater_Docks_Masterplan_R7_1.json")))
    links = []
    for a,b in itertools.combinations(sorted(recs),2):
        _,ra,ga = recs[a]
        _,rb,gb = recs[b]
        shared = sorted(ra & rb)
        if not ga.Intersects(gb):
            continue
        area = ga.Intersection(gb).GetArea()
        if area > 1e-6:
            links.append(dict(a=a,b=b,common_roads=shared,kind=classify(a,b,shared),
                              reserve_overlap_m2=rounded(area)))
    physical = components(recs,[(x["a"],x["b"]) for x in links])
    shared = components(recs,[(x["a"],x["b"]) for x in links if x["common_roads"]])
    deps = {}
    for key,(r,roads,reserve) in sorted(recs.items()):
        approaches = {}
        for road in sorted(roads):
            off,s = project(tracks[road],r["point_xz"])
            official = [(a,b) for a,b in sections[road] if a-.01<=s<=b+.01]
            # Use the existing explicit hold at junctions when one was registered.
            # At a crossing, use center chainage only; no fictional longitudinal
            # authority is assigned from the 2D reserve.
            lo,hi = official[0] if key.startswith("J") and official else (s,s)
            spans = [x["s_m"] for x in staging.get(road,[])]
            overlaps = [x for x in spans if x[0]<hi and lo<x[1]]
            lower = [b for a,b in spans if b<=lo]
            higher = [a for a,b in spans if a>=hi]
            approaches[road] = dict(projected_station_m=rounded(s),lateral_offset_m=rounded(off),
                                    projected_nominal_level_m=rounded(authored_at(profiles[road],s)[1]),
                                    authored_hold_including_point=official,
                                    chainage_touching_staged_span=overlaps,
                                    metres_from_lower_staging=rounded(lo-max(lower)) if lower else None,
                                    metres_to_higher_staging=rounded(min(higher)-hi) if higher else None)
            if key.startswith("PC"):
                approaches[road]["register_station_m"]=r["chainage_m"]
        sites = overlapping_sites(reserve,roads,fixed_plan)
        deps[key] = dict(roads=list(sorted(roads)),approaches=approaches,
                         positive_site_overlap_count=len(sites),site_overlaps=sites[:5],
                         source_crossing_records=r.get("records",[]),
                         status="HELD_PLAN_ONLY")
    kinds = sorted({x["kind"] for x in links})
    return dict(status="NO_OPENING_OR_PAVEMENT_APPROVAL",junctions=len(reg["junctions"]),
                crossing_sites=len(reg["physical_crossing_candidates"]),
                crossing_source_records=sum(len(x["records"]) for x in reg["physical_crossing_candidates"]),
                contact_counts={k:sum(x["kind"]==k for x in links) for k in kinds},
                plan_screen=dict(survey_step_m=steps,junction_buffer_m=JUNCTION_BUFFER,
                                 crossing_ribbon_buffer_m=CROSSING_BUFFER),
                same_road_joint_design_groups=[x for x in shared if len(x)>1],
                additional_spatial_coordination_links=[x for x in links if not x["common_roads"]],
                isolated_among_all_held_sites=[x[0] for x in physical if len(x)==1],
                strongest_same_road_pairs=sorted((x for x in links if x["common_roads"]),
                                                 key=lambda q:(-q["reserve_overlap_m2"],q["a"],q["b"])),
                held_records=deps,
                limits="Conservative plan envelopes only; same-road overlap is not pavement fusion, and isolation is not approval. Staging chainage alone is not native support. Full shared-surface, grade, physical caps, strict rider and visibility/swept-path QA must still pass.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify", action="store_true")
    args=p.parse_args()
    output=json.dumps(analyze(),indent=2)+"\n"
    if args.verify and TARGET.read_text()!=output:
        raise SystemExit("Junction/crossing dependency evidence changed")
    print(output,end="")


if __name__=="__main__":
    main()
