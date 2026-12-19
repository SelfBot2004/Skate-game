"""Native-sample feasibility screen, not a road fixture or drainage design."""
import argparse
import json
import math
from pathlib import Path

from n08_gap_screen import (
    ASPHALT_HALF, FEATHER, KERB, WALK, authored_at, bell, get, polygon, shift,
    station_grid, strip,
)

TARGET=Path("docs/breakwater-docks/qa/n08-detour-levels.json")
LO, HI, OFFSET=19.,71.,4.15
PROBES=(-1.55,-.9,0.,.9,1.55)
CROSSFALL=.015  # same transverse profile as the original N08 walk
GRADE=.04       # game-map design screen, not a standards claim
FEATHER_GRADE=1/3
MATCH_M=.0015


def axes():
    profile=next(x["stations_m_x_z_y"] for x in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if x["id"]=="N08")
    base=lambda s:authored_at(profile,s)[0]
    walk=lambda s:shift(base,s,ASPHALT_HALF+KERB+WALK/2+OFFSET*bell(s,LO,HI))
    return base,walk,profile


def probes():
    base,walk,_=axes()
    ss=station_grid(LO,HI,.125)
    plan={x["id"]:x for x in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]}
    dune=plan["D-N08-02"]["point"]
    edge=[shift(base,s,ASPHALT_HALF) for s in (44.75,45.,45.25)]
    return dict(base=[shift(walk,s,u) for s in ss for u in PROBES]+[dune,*edge,plan["L-N08-02"]["point"]],
                lower=[shift(walk,s,u) for s in (LO,LO+.125) for u in PROBES],
                south=[shift(walk,s,u) for s in (HI-.125,HI) for u in PROBES])


def parse_log(path):
    prefix="N08_DETOUR_NATIVE "
    rows=[json.loads(x[len(prefix):]) for x in path.read_text().splitlines() if x.startswith(prefix)]
    if len(rows)!=1:
        raise ValueError("Expected one native sample record")
    return rows[0]


def analyze(record):
    base,walk,profile=axes()
    ss=station_grid(LO,HI,.125)
    n=len(ss)
    expected=probes()
    for key in expected:
        if (len(record[key]["samples"])!=len(expected[key])
                or record[key]["macro_owners"]!=1
                or not all(record[key]["samples"])):
            raise ValueError(f"Incomplete native sampling: {key}")
    fringe=record["base"]["samples"][:n*5]
    if any(row[1]!="MacroFormationCollision" for row in fringe):
        raise ValueError("Existing non-terrain body meets the proposed detour; inspect before grading")
    macro=[fringe[5*i:5*i+5] for i in range(n)]
    ports={key:record[key]["samples"] for key in ("lower","south")}
    for key,owner in (("lower","N08Lower"),("south","N08South")):
        regions={1:("LeftKerb","LeftFootway"),2:("LeftFootway",),3:("LeftFootway","LeftFeather")}
        if not all(r[0] in {owner+suffix for suffix in regions[j%5]}
                   for j,r in enumerate(ports[key]) if j%5 in regions):
            raise ValueError(f"Expected actual east footway support at {key} portal: {ports[key]}")
    ends=[ports["lower"][2][2],ports["south"][7][2]]
    path_length=[math.dist(walk(a),walk(b)) for a,b in zip(ss,ss[1:])]
    station_offsets=[0.]
    for d in path_length:
        station_offsets.append(station_offsets[-1]+d)
    grades=[]
    for scenario in ("existing_surface_at_detour", "portal_tied_ribbon"):
        if scenario=="existing_surface_at_detour":
            rows=[[r[2] for r in col[1:4]] for col in macro]
        else:
            reference=[authored_at(profile,s)[1] for s in ss]
            z=[]
            for i in range(n):
                t=station_offsets[i]/station_offsets[-1]
                z.append(reference[i]+(1-t)*(ends[0]-reference[0])+t*(ends[1]-reference[-1]))
            rows=[[y+u*CROSSFALL for u in (-WALK/2,0.,WALK/2)] for y in z]
        max_long=max(abs(rows[i+1][j]-rows[i][j])/math.dist(
            shift(walk,ss[i+1],u),shift(walk,ss[i],u))
            for i in range(n-1) for j,u in enumerate((-WALK/2,0.,WALK/2)))
        max_cross=max(abs(r[2]-r[0])/WALK for r in rows)
        fr=[(abs(rows[i][j]-macro[i][k][2])/FEATHER,ss[i],j)
            for i in range(n) for j,k in ((0,0),(2,4))]
        max_fr=max(fr)
        match=max(abs(rows[i][j]-r[2]) for i,probe in ((0,ports["lower"][1:4]),(-1,ports["south"][6:9]))
                  for j,r in enumerate(probe))
        grades.append(dict(profile=scenario,max_grade_pct=round(max_long*100,5),
                           max_crossfall_pct=round(max_cross*100,5),
                           max_feather_grade_pct=round(max_fr[0]*100,5),
                           worst_feather_at_s=max_fr[1],worst_feather_side="inner" if max_fr[2]==0 else "outer",
                           portal_max_mismatch_mm=round(1000*match,5),
                           passes_sampled_level_gate=max_long<=GRADE and max_cross<=.02
                           and max_fr[0]<=FEATHER_GRADE and match<=MATCH_M))
    # The detached inner feather is not a valid standalone mesh near the portals:
    # it intersects the unchanged road/kerb until the proposed walk pulls away.
    fixed=strip(base,ss,-ASPHALT_HALF,ASPHALT_HALF+KERB)
    inner_feather=strip(walk,ss,-(WALK/2+FEATHER),-WALK/2)
    overlap=fixed.Intersection(inner_feather).GetArea()
    conflict_intervals=[]
    for a,b in zip(ss,ss[1:]):
        if fixed.Intersection(strip(walk,[a,b],-(WALK/2+FEATHER),-WALK/2)).GetArea()>1e-8:
            if conflict_intervals and conflict_intervals[-1][1]==a:
                conflict_intervals[-1][1]=b
            else:
                conflict_intervals.append([a,b])
    walk_hard=strip(walk,ss,-WALK/2,WALK/2)
    walk_work=strip(walk,ss,-(WALK/2+FEATHER),WALK/2+FEATHER)
    caps={}
    for key in ("lower","south"):
        if len(record[key]["caps"])!=2:
            raise ValueError("Existing closure not intact")
        for name,c in record[key]["caps"].items():
            g=polygon(c)
            caps[f"{key}:{name}"]={"walk_hard_clearance_m":round(walk_hard.Distance(g),5),
                                   "walk_with_feather_clearance_m":round(walk_work.Distance(g),5)}
    drain,edge0,edge1,edge2,lamp=record["base"]["samples"][n*5:]
    if any(r[1]!="MacroFormationCollision" for r in (drain,edge0,edge1,edge2)):
        raise ValueError("Drain/gutter probe does not hit the expected unbuilt terrain")
    nominal_edge=[authored_at(profile,s)[1]-.02*(ASPHALT_HALF-.24/2) for s in (44.75,45.,45.25)]
    return dict(status="READ_ONLY_LEVEL_SCREEN_NO_MESH_OR_ROUTE_APPROVAL",stations=n,
                native_columns={k:len(v) for k,v in expected.items()},path_length_m=round(station_offsets[-1],5),
                screens=dict(max_longitudinal_pct=GRADE*100,max_crossfall_pct=2.,max_feather_pct=round(FEATHER_GRADE*100,5),
                             portal_tolerance_mm=MATCH_M*1000),
                profiles=grades, portals=dict(lower=ports["lower"],south=ports["south"]),
                inner_feather_tie=dict(untrimmed_overlap_with_fixed_road_and_kerb_m2=round(overlap,5),
                                       sampled_conflict_intervals_s=conflict_intervals,
                                       requires_single_owner_portal_taper=bool(conflict_intervals)),
                cap_plan_clearances=caps, drain=dict(anchor_y_m=drain[2],lamp_base_y_m=lamp[2],
                     raw_terrain_at_asphalt_edge_y_m=[r[2] for r in (edge0,edge1,edge2)],
                     nominal_asphalt_edge_y_m=nominal_edge,
                     anchor_minus_nominal_edge_mm=round(1000*(drain[2]-nominal_edge[1]),5),
                     limitation="Native hit is raw substrate, not an installed grate or surveyed invert. Water flow is not proven."),
                limits="Both fixtures sampled separately with both caps intact. The clearances are from actual cap polygons in plan, not collision proof for a new scene. No route or access changed.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--probes",action="store_true")
    p.add_argument("--log",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    if a.probes:
        print(json.dumps(probes()))
        return
    if not a.log:
        p.error("--log is required unless printing probe inputs")
    text=json.dumps(analyze(parse_log(a.log)),indent=2)+"\n"
    if a.verify and TARGET.read_text()!=text:
        raise SystemExit("N08 level screen changed")
    print(text,end="")


if __name__=="__main__":
    main()
