"""Evaluate N08 taper ownership from measured levels; no scene or collider changes."""
import argparse
import json
import math
from pathlib import Path

from n08_detour_levels import (
    ASPHALT_HALF, CROSSFALL, FEATHER, FEATHER_GRADE, HI, KERB, LO, WALK,
    authored_at, axes, parse_log, polygon, probes, shift, station_grid, strip,
)
from n08_gap_screen import get, normal, point

TARGET = Path("docs/breakwater-docks/qa/n08-portal-taper.json")
UPSTAND = .12
ROAD_CROWN = .02 * (ASPHALT_HALF - .12)
EDGE = ASPHALT_HALF + KERB
STEP = .125
MIN_ALTITUDE = .001
SNAP = .003


def mix(a, b, t):
    return tuple(x + (y-x)*t for x, y in zip(a, b))


def configure(snap=False):
    base, walk, profile = axes()
    ss = station_grid(LO, HI, STEP)
    kerb = [shift(base, s, EDGE) for s in ss]
    inner = [shift(walk, s, -WALK/2) for s in ss]
    revision = []
    rows = []
    for i, (k, requested) in enumerate(zip(kerb, inner)):
        s = ss[i]
        n = normal(base, s)
        lateral = sum((a-b)*u for a,b,u in zip(requested,k,n))
        w = k if i in (0,len(ss)-1) or (snap and lateral < SNAP) else requested
        adjustment = tuple(a-b for a,b in zip(w,requested))
        revision.append(math.hypot(*adjustment))
        outer, feather = (tuple(a+b for a,b in zip(shift(walk,s,u),adjustment))
                          for u in (WALK/2,WALK/2+FEATHER))
        d = math.dist(k, w)
        # For a narrow bay share ONE middle vertex and topological edge.
        # For a wide bay keep both .65m feathers and leave the middle untouched.
        joined = d <= 2*FEATHER
        f = .5 if joined else FEATHER/d
        a = mix(k, w, f)
        b = a if joined else mix(w, k, f)
        rows.append((k, a, b, w, d, joined, outer, feather))
    return base, walk, profile, ss, max(revision), rows


def inputs(rows):
    native = probes()
    # Retain the native portal and cap snapshots, use new interior columns.
    native["base"] = [p for _, a, b, *_ in rows for p in (a, b)]
    return native


def shape(rows, start, finish):
    a,b = 0,len(rows)-1
    while a+1 < b and rows[a][start] == rows[a][finish] and rows[a+1][start] == rows[a+1][finish]:
        a += 1
    while b-1 > a and rows[b][start] == rows[b][finish] and rows[b-1][start] == rows[b-1][finish]:
        b -= 1
    rows = rows[a:b+1]
    points = [row[start] for row in rows] + [row[finish] for row in reversed(rows)]
    clean = [p for i, p in enumerate(points) if p != points[i-1]]
    g = polygon(clean)
    if not g.IsValid() or g.GetArea() <= 0:
        raise ValueError(f"Invalid taper footprint {start}:{finish}")
    return g


def analyze(record, config):
    base, walk, profile, ss, max_revision, rows = config
    req = inputs(rows)
    for key, coords in req.items():
        if (record[key]["macro_owners"] != 1 or len(record[key]["samples"]) != len(coords)
                or not all(record[key]["samples"]) or (key != "base" and len(record[key]["caps"]) != 2)):
            raise ValueError(f"Incomplete terrain or cap checks in {key}")
    raw = record["base"]["samples"]
    if any(r[1] != "MacroFormationCollision" for r in raw):
        raise ValueError("Unexpected non-macro support in the proposed verge")
    for key, prefix, indices in (("lower","N08Lower",(1,2)),("south","N08South",(6,7))):
        results = record[key]["samples"]
        if (results[indices[0]][0] not in {prefix+"LeftFootway",prefix+"LeftKerb"}
                or results[indices[1]][0] != prefix+"LeftFootway"):
            raise ValueError(f"Wrong existing kerb/footway in {key}")

    reference = [authored_at(profile, s)[1] for s in ss]
    lengths = [0.]
    for a, b in zip(ss, ss[1:]):
        lengths.append(lengths[-1] + math.dist(walk(a), walk(b)))
    y0 = record["lower"]["samples"][2][2]-reference[0]
    y1 = record["south"]["samples"][7][2]-reference[-1]
    widths, faces, walk_levels = [], [], []
    max_slope = [0., 0., ""]
    seam_checks, area = 0, 0.
    for i,(k,a,b,w,d,joined,_,_) in enumerate(rows):
        t = lengths[i]/lengths[-1]
        ky = reference[i]-ROAD_CROWN+UPSTAND
        wy = reference[i]+mix((y0,), (y1,), t)[0]-WALK/2*CROSSFALL
        if d == 0:
            # Same authored node for both roles at the zero-area portal.
            if abs(wy-ky) > .0015:
                raise ValueError("Zero-width shared boundary has a visible step")
            wy = ky
        ay, by = raw[2*i][2], raw[2*i+1][2]
        if joined:
            # Carry the two fixed hard-surface levels first; ease back to
            # measured terrain only as each tie reaches its full width.
            u = d/(2*FEATHER)
            blend = u*u*(3-2*u)
            ay = by = .5*(ky+wy)*(1.-blend) + ay*blend
        xyz = tuple((p[0],y,p[1]) for p,y in zip((k,a,b,w),(ky,ay,by,wy)))
        if joined:
            if xyz[1] != xyz[2]:
                raise ValueError("Joined verge does not reuse the identical seam vertex")
            seam_checks += 1
        if i == 0 or i == len(rows)-1:
            if not xyz[0] == xyz[1] == xyz[2] == xyz[3]:
                raise ValueError("Shared portal isn't one vertex")
        faces.append(xyz)
        walk_levels.append((wy,wy+WALK*CROSSFALL))
        for left,right,key in ((0,1,"kerb"),(2,3,"walk")):
            h = math.dist((xyz[left][0],xyz[left][2]),(xyz[right][0],xyz[right][2]))
            if h > 0:
                widths.append(h)
                candidate = [abs(xyz[left][1]-xyz[right][1])/h,ss[i],key]
                max_slope = max(max_slope,candidate)

    fixed = strip(base,ss,-(EDGE+WALK+FEATHER),EDGE)
    hard, out = shape(rows,3,6), shape(rows,3,7)
    walk_width_error = max(abs(math.dist(row[3],row[6])-WALK) for row in rows)
    walk_grade = max(abs(walk_levels[i+1][j]-walk_levels[i][j])/math.dist(rows[i][col],rows[i+1][col])
                     for i in range(len(rows)-1) for j,col in enumerate((3,6)))
    endpoint_error = max(abs(walk_levels[i][0]-record[key]["samples"][j][2])
                         for i,key,j in ((0,"lower",1),(-1,"south",6)))

    g0, g1 = shape(rows,0,1), shape(rows,2,3)
    overlaps = {
        "fixed_to_kerb_tie":fixed.Intersection(g0).GetArea(),
        "fixed_to_walk_tie":fixed.Intersection(g1).GetArea(),
        "kerb_tie_to_walk_tie":g0.Intersection(g1).GetArea(),
        "both_ties_to_hard_walk":g0.Union(g1).Intersection(hard).GetArea(),
    }
    intended = shape(rows,0,3)
    # Compare each ruled strip cell against the full intended band minus its
    # deliberately preserved central substrate. This also tests the split cell
    # on either side of a shared-edge transition.
    altitudes = []
    inverted = 0
    max_triangle_grade = (0.,0.,0)
    for i in range(len(rows)-1):
        for l,r in ((0,1),(2,3)):
            a,b,c,d = faces[i][l],faces[i][r],faces[i+1][l],faces[i+1][r]
            for p,q,t in ((a,b,c),(b,d,c)):
                if len({p,q,t}) < 3:
                    continue
                dx,dy,dz = (q[j]-p[j] for j in range(3))
                ex,ey,ez = (t[j]-p[j] for j in range(3))
                det = dx*ez-dz*ex
                if det <= 1e-14:
                    inverted += 1
                if abs(det) <= 1e-14:
                    continue
                area += abs(det)/2
                altitudes.append(abs(det)/max(math.hypot(dx,dz),math.hypot(ex,ez),math.hypot(dx-ex,dz-ez)))
                gx,gz = (dy*ez-dz*ey)/det,(dx*ey-dy*ex)/det
                max_triangle_grade = max(max_triangle_grade,(math.hypot(gx,gz),ss[i],l))
    removed = intended.Difference(g0.Union(g1))
    preserved = shape(rows,1,2)
    partition_error = removed.SymDifference(preserved).GetArea()
    residual = abs(intended.GetArea()-area-preserved.GetArea())
    caps = {f"{key}:{name}":polygon(c) for key in ("lower","south")
            for name,c in record[key]["caps"].items()}
    assets = {x["id"]:x for x in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]}
    lamp = point(assets["L-N08-02"]["point"]).Buffer(.65,32)
    drain = point(assets["D-N08-02"]["point"])
    ties = g0.Union(g1)
    walk_formation = out.Union(g1)
    cap_walk = min(walk_formation.Distance(g) for g in caps.values())
    lamp_clearance = g0.Union(walk_formation).Distance(lamp)
    small = sum(w < MIN_ALTITUDE for w in altitudes)
    drain_xz = assets["D-N08-02"]["point"]
    sd = min(station_grid(43.,47.,.001),key=lambda s:math.dist(drain_xz,base(s)))
    drain_inset = ASPHALT_HALF-sum((a-b)*u for a,b,u in zip(drain_xz,base(sd),normal(base,sd)))
    checks = dict(
        positive_partition=(inverted == 0 and all(x < 1e-7 for x in overlaps.values())
                            and residual < 1e-7 and partition_error < 1e-7),
        shared_zero_width_portals=True,
        verge_triangle_grade=max_triangle_grade[0] <= FEATHER_GRADE,
        unchanged_walk_width=walk_width_error < 1e-10,
        walk_grade_and_portal=walk_grade<=.04 and endpoint_error<=.0015,
        lamp_reserve_clearance=lamp_clearance >= .40,
        cap_clearance_not_reduced=cap_walk >= .821-1e-6,
        no_sub_millimetre_triangles=small == 0,
    )
    return dict(status="PLAN_AND_MEASURED_LEVEL_PROOF_ONLY",station_count=len(rows),
                sampled_verge_columns=len(raw),caps_retained=len(caps),shared_vertices=seam_checks,
                union_residual_m2=round(residual,9),preserved_terrain_difference_m2=round(partition_error,9),
                overlaps_m2={k:round(v,9) for k,v in overlaps.items()},
                inverted_or_collapsed_triangles=inverted,tie_area_m2=round(area,6),middle_terrain_retained_m2=round(removed.GetArea(),6),
                max_verge_cross_slope_pct=round(100*max_slope[0],5),max_slope_s=max_slope[1],
                max_slope_side=max_slope[2],max_verge_triangle_grade_pct=round(100*max_triangle_grade[0],5),
                max_triangle_grade_s=max_triangle_grade[1],max_walk_translation_mm=round(max_revision*1000,5),
                max_walk_grade_pct=round(walk_grade*100,5),walk_portal_mismatch_mm=round(endpoint_error*1000,6),
                min_walk_work_cap_clearance_m=round(cap_walk,5),
                lamp_reserve_clearance_m=round(lamp_clearance,5),
                drain_anchor_in_taper=ties.Intersects(drain),drain_inset_from_east_asphalt_edge_m=round(drain_inset,6),
                minimum_nonzero_width_mm=round(1000*min(widths),7),
                min_triangle_altitude_mm=round(1000*min(altitudes),7),triangles_under_1mm=small,checks=checks,passes=all(checks.values()),
                limits="Not emitted as geometry; no new native floor, barrier or traffic approval. Fixed drain is not a modeled grate.")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--probes",action="store_true")
    p.add_argument("--log",type=Path)
    p.add_argument("--verify",action="store_true")
    p.add_argument("--snap",action="store_true",help="apply the shared-edge prefix and suffix")
    p.add_argument("--reference-log",type=Path,help="unsnapped run for a verified comparison")
    a = p.parse_args()
    config = configure(a.snap)
    if a.probes:
        print(json.dumps(inputs(config[-1])))
        return
    if not a.log:
        p.error("--log required")
    native = parse_log(a.log)
    result = analyze(native,config)
    if a.reference_log:
        if not a.snap:
            p.error("--reference-log requires --snap for the candidate log")
        reference = parse_log(a.reference_log)
        if any(reference[key] != native[key] for key in ("lower","south")):
            raise ValueError("Portal/cap controls disagree between the two exact native runs")
        result = dict(unchanged_portal_cap_controls=True,
                      reference=analyze(reference,configure()),candidate=result)
    if a.verify and not a.reference_log:
        p.error("--verify requires the reference and candidate logs")
    result = json.dumps(result,indent=2)+"\n"
    if a.verify and TARGET.read_text() != result:
        raise SystemExit("N08 taper evidence changed")
    print(result,end="")


if __name__ == "__main__":
    main()
