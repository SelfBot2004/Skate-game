"""Read-only J19 three-arm portal and centreline-turn feasibility screen."""
import argparse
import itertools
import json
import math
from pathlib import Path

from j17_preflight import authored_at, get, polygon
from j17_turn_screen import CLEAR, STEP, VEHICLES, add, dot, left, poses, unit
from junction_crossing_dependencies import plan_shapes

TARGET = Path("docs/breakwater-docks/qa/j19-mini-preflight.json")
PORTALS = {
    "north": ("E03", "E03WestClosedQA", 69.75, 1, 3.5),
    "south": ("E03", "E03MidClosedQA", 89.5, -1, 3.5),
    "east": ("E05", "E05WestRecoveredQA", 12.25, -1, 3.5),
}
KERB = .16
WALK = 1.8
FEATHER = .65
PLAN_MARGIN = .40


def box(p,u,lo,hi,width):
    return polygon([add(add(p,u,s),left(u),t)
                    for s,t in [(lo,-width),(hi,-width),(hi,width),(lo,width)]])


def union(parts):
    it=iter(parts)
    out=next(it).Clone()
    for p in it:
        out=out.Union(p)
    return out


def analyze(native):
    terrains={r["id"]:r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    fixtures = {}
    arms = {}
    keep = None
    for k,(road,case,s,d,w) in PORTALS.items():
        r = native[case]
        row = r["rows"][str(s)]
        deep = r["rows"][str(s-d*.25)]
        if len(r["native_caps"]) != 2 or len(row["samples"]) != 11:
            raise ValueError(f"Missing hold or native support {k}")
        for data in (row,deep):
            if any(x is None or not x[1].startswith(("E03Central","E05West")) for x in data["samples"]):
                raise ValueError(f"Missing staged floor {k}, {data}")
            roles=("Carriageway","TieInCaps") if data is row else ("Carriageway",)
            if any(not x[1].endswith(roles) for x in data["samples"][3:8]):
                raise ValueError(f"Wrong pavement roles {k}, {data}")
        p=tuple(row["xz"])
        q=authored_at(terrains[road],s+d*.12)[0]
        # Get the inward orientation from the native right-vector, then choose sign
        # using the next point in the approved analytic survey direction.
        v=unit(left(tuple(row["right"])))
        if dot(v,add(q,p,-1.))<0:
            v=add((0.,0.),v,-1.)
        arms[k]=(p,v,w)
        clip=box(p,v,0.,100.,100.)
        keep=clip if keep is None else keep.Intersection(clip)
        fixtures[k]=dict(road=road,fixture=case,chainage=s,xz=p,inward_xz=v,native_right_xz=row["right"],native_caps=r["native_caps"],
                         sampled_portal_surface_y={str(x[0]):x[2] for x in row["samples"]},
                         max_native_level_delta_over_quarter_m_mm=round(1000*max(abs(x[2]-y[2])
                                                     for x,y in zip(row["samples"],deep["samples"])),4))
    junction=next(r["point_xz"] for r in get("R7_2_Traffic_and_Detail_Register.json")["junctions"] if r["id"]=="J19")
    # Sufficient lead for all arms to intersect. Clipped at the exact portals.
    core=union(box(p,u,0.,math.dist(p,junction)+2.,w) for p,u,w in arms.values()).Intersection(keep)
    keep=keep.Buffer(0.)
    # A plane through the three centre pins is a diagnostic baseline. A
    # real splice must preserve crown, hard kerb and footway roles at all
    # pins, not pretend that the common plane is a suitable surface.
    p0,p1,p2 = (fixtures[k]["xz"] for k in ("north","south","east"))
    y0,y1,y2 = (fixtures[k]["sampled_portal_surface_y"]["0.0"] for k in ("north","south","east"))
    ex,ez = add(p1,p0,-1.)
    fx,fz = add(p2,p0,-1.)
    dy,dz = y1-y0,y2-y0
    determinant=ex*fz-ez*fx
    dx=(dy*fz-dz*ez)/determinant
    dz=(ex*dz-fx*dy)/determinant
    delta={"asphalt":[],"other":[]}
    for q in fixtures.values():
        for raw,value in q["sampled_portal_surface_y"].items():
            u=float(raw)
            point_xz=add(q["xz"],q["native_right_xz"],u)
            y=y0+dot((dx,dz),add(point_xz,p0,-1.))
            delta["asphalt" if abs(u)<3.5 else "other"].append(abs(value-y))
    flat_layer_proxy=dict(centre_pin_plane_grade_pct=round(math.hypot(dx,dz)*100,4),
                          max_asphalt_portal_error_mm=round(max(delta["asphalt"])*1000,4),
                          max_kerb_footway_portal_error_mm=round(max(delta["other"])*1000,4))
    draw=[]
    risks=list(plan_shapes(get("Breakwater_Docks_Masterplan_R7_1.json")))
    active_roads={"E03","E05"}
    levels=[x["sampled_portal_surface_y"]["0.0"] for x in fixtures.values()]
    reach = []
    for (a,pa),(b,pb) in itertools.combinations(fixtures.items(),2):
        dist=math.dist(pa["xz"],pb["xz"])
        dy=abs(pa["sampled_portal_surface_y"]["0.0"]-pb["sampled_portal_surface_y"]["0.0"])
        reach.append(dict(arms=[a,b],distance_m=round(dist,4),centreline_level_difference_mm=round(dy*1000,4),
                          chord_grade_pct=round(dy/dist*100,4)))
    for fillet in (0.,2.,4.,6.):
        asphalt = core if not fillet else core.Buffer(fillet,32).Buffer(-fillet,32).Union(core).Intersection(keep)
        formation = asphalt.Buffer(KERB+WALK+FEATHER,32).Intersection(keep)
        pads = []
        for key,layer,g in risks:
            if key in active_roads or formation.Distance(g)>2.:
                continue
            pads.append((formation.Distance(g),key,layer,formation.Intersection(g).GetArea() if formation.Intersects(g) else 0.))
        turns=[]
        for a,b in [("north","east"),("east","north"),("south","east"),("east","south")]:
            pavement=union([asphalt]+[box(p,u,-20.,.0001,w) for p,u,w in (arms[a],arms[b])])
            for proxy,(front,rear,w,radius) in VEHICLES.items():
                route=poses(arms[a],arms[b],radius)
                violation=0.
                if route:
                    pad=CLEAR+STEP*(1+math.hypot(max(front,rear),w)/radius)
                    for p,u in route:
                        swept=box(p,u,-rear,front,w).Buffer(pad,16)
                        violation=max(violation,swept.Difference(pavement).GetArea())
                turns.append(dict(arms=[a,b],proxy=proxy,samples=len(route),
                                  max_outside_asphalt_m2=round(violation,6) if route else None,
                                  passes_centreline_proxy=bool(route) and violation<=1e-7))
        draw.append(dict(fillet_m=fillet,asphalt_m2=round(asphalt.GetArea(),4),
                         nearest_protected_plan_items=[dict(id=k,layer=l,clearance_m=round(d,4),overlap_m2=round(o,5))
                                                       for d,k,l,o in sorted(pads)],
                         all_protected_plan_margins_pass=all(d>=PLAN_MARGIN for d,*_ in pads),
                         turns=turns))
    return dict(status="PLAN_ONLY_ALL_J19_PORTAL_CAPS_REMAIN",native_portals=fixtures,
                centreline_level_range_mm=round(1000*(max(levels)-min(levels)),4),
                portal_chord_checks=reach,centre_pin_only_plane=flat_layer_proxy,variants=draw,
                limits="Native heights are from independent held fixtures; proposed centreline proxy uses planar fillets and virtual leads. Chord grades do not prove local grades, kerb returns, wheel tracking, actual lane turns or accessible crossings. No scene edited.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("log",type=Path)
    p.add_argument("--verify",action="store_true")
    args=p.parse_args()
    prefix="J19_PORTALS "
    native=json.loads(next(row[len(prefix):] for row in args.log.read_text().splitlines() if row.startswith(prefix)))
    data=json.dumps(analyze(native),indent=2)+"\n"
    if args.verify and TARGET.read_text()!=data:
        raise SystemExit("J19 preflight changed")
    print(data,end="")


if __name__=="__main__":
    main()
