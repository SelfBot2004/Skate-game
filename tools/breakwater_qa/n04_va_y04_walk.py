"""Exact-source N04 footway/lamp detour preflight, no runtime or ledger changes."""
import argparse
import json
import math
from pathlib import Path

from j17_preflight import authored_at, get, polygon
from j19_surface_export import macro_height, derivative, union
from road_followup_audit import reserve_geometry, mk_index, footprint_checks
from next_road_spans import line

DIR=Path("examples/breakwater_r74/n04_va_y04_walk")
QA=Path("docs/breakwater-docks/qa/n04-va-y04-walk-plan.json")
SEED=Path("examples/breakwater_r74/va_y04/VA_Y04.json")
TERRAIN="Breakwater_Docks_R7_1_Terrain_and_Levels.json"


def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,t):return tuple(x*t for x in a)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def lerp(a,b,t):return add(a,mul(sub(b,a),t))
def norm(a):return mul(a,1/math.hypot(*a))
def smooth(t):
    t=min(1.,max(0.,t))
    return t*t*(3.-2.*t)
def cross(a,b,c):
    x,y=sub(b,a),sub(c,a)
    return x[0]*y[1]-x[1]*y[0]


def cubic(p,a,b,q):
    points=[]
    for i in range(113):
        t=i/112
        points.append(tuple((1-t)**3*w+3*(1-t)**2*t*x+3*(1-t)*t*t*y+t**3*z for w,x,y,z in zip(p,a,b,q)))
    return points


def strip(points,radius,first,last,pins=None):
    left,right=[],[]
    for i,p in enumerate(points):
        d=first if i==0 else last if i==len(points)-1 else norm(sub(points[i+1],points[i-1]))
        w=mul((-d[1],d[0]),radius)
        left.append(add(p,w))
        right.append(sub(p,w))
    if pins:
        for i, (a,b) in pins.items():left[i],right[i]=a,b
    assert all(abs(math.dist(a,b)-2*radius)<.00012 for a,b in zip(left,right))
    shape=polygon(left+right[::-1])
    assert shape.IsValid()
    return left,right,shape


def xz(p): return p[0],p[2]


def old_va_at(p,triangles):
    near=[]
    for tri in triangles:
        a,b,c=map(xz,tri)
        d=cross(a,b,c)
        if abs(d)<1e-10:continue
        w=[cross(p,b,c)/d,cross(a,p,c)/d,cross(a,b,p)/d]
        if min(w)>-.00025:
            near.append(sum(x*y[1] for x,y in zip(w,tri)))
    assert near and max(near)-min(near)<.00004,p
    return near[0]


def design(native=False):
    source=json.loads((DIR/"native-portals.json").read_text())
    va=json.loads(SEED.read_text())
    gdir=norm(sub(va["source_road_anchor_xz"],va["mouth_xz"]))
    crossdir=(-gdir[1],gdir[0])
    origin=lerp(va["mouth_xz"],va["source_road_anchor_xz"],.395)
    a,b=(add(origin,mul(crossdir,t)) for t in [-3.,3.])
    gate_corridor=polygon([add(va["mouth_xz"],mul(crossdir,3.)),sub(va["mouth_xz"],mul(crossdir,3.)),
        sub(va["source_road_anchor_xz"],mul(crossdir,3.)),add(va["source_road_anchor_xz"],mul(crossdir,3.))])
    old_edges=[]
    for key in ["62","81"]:
        w=source["old_walk"][key]
        # Positive N04 offset is geographical west.
        old_edges.append(tuple(w["edges"][k] for k in ["5.46","3.66"]))
    p,q=[lerp(xz(x),xz(y),.5) for x,y in old_edges]
    u,v=(norm(source["old_walk"][k]["forward"]) for k in ["62","81"])
    assert u[1]>.98 and v[1]>.99
    start=cubic(p,add(p,mul(u,2)),sub(a,mul(crossdir,2)),a)
    m=add(b,mul(crossdir,.8))
    end=[b]+cubic(m,add(m,mul(crossdir,2.5)),sub(q,mul(v,2.6)),q)
    cross_rows=[lerp(a,b,i/32) for i in range(33)]
    rows=[start,cross_rows,end]
    directions=[(u,crossdir),(crossdir,crossdir),(crossdir,v)]
    width=.9
    pins=[{0:tuple(map(xz,old_edges[0]))},None,{-1:tuple(map(xz,old_edges[1]))}]
    strips=[strip(s,width,*n,pin) for s,n,pin in zip(rows,directions,pins)]
    planned=union(s[2] for s in strips)
    assert planned.IsValid() and planned.GetGeometryName()=="POLYGON" and planned.GetGeometryCount()==1
    # Crossing remains the original 6m x 1.8m full-width native asphalt, not a
    # raised table or a second collider. North/south concrete stop on its edges.
    assert abs(strips[1][2].GetArea()-10.8)<1e-8
    assert strips[1][2].Difference(gate_corridor).GetArea()<1e-8
    assert strips[1][2].Difference(polygon(va["corridor_outline_xz"])).GetArea()<1e-8
    assert strips[0][2].Union(strips[2][2]).Intersection(gate_corridor).GetArea()<1e-8
    widths=[math.dist(x,y) for l,r,_ in strips for x,y in zip(l,r)]

    common,wide,land=reserve_geometry()
    guards=common|wide["N04"]
    guards.pop("N04")
    checks=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    clear=footprint_checks(planned,checks,12)
    assert land.Contains(planned) and clear[0][0]>.40,clear[:3]

    # Side works only, including the outer allowance. No grading width added
    # through the gate; no allowance trimmed out of the usable path.
    raw_outer=union(line(s).Buffer(.9+.12,24) for s in rows)
    site=raw_outer.Difference(gate_corridor).Union(strips[1][2])
    outer_clear=footprint_checks(site,checks,12)
    assert site.IsValid() and land.Contains(site) and outer_clear[0][0]>.40,outer_clear[:3]

    profile=mk_index()["N04"]["profile"]
    def old(s,u):
        c,_=authored_at(profile,s)
        x,y=(authored_at(profile,k)[0] for k in (s-.12,s+.12))
        return add(c,mul(norm((x[1]-y[1],y[0]-x[0])),u))
    def curved_band(s0,s1,u0,u1):
        stations=[s0+(s1-s0)*i/352 for i in range(353)]
        return polygon([old(s,u0) for s in stations]+[old(s,u1) for s in stations[::-1]])
    keep_n04=curved_band(61.75,81.5,-3.5,3.5)
    assert site.Intersection(keep_n04).GetArea()<1e-8
    old_formation=union([curved_band(62.,65.,3.5,6.11),curved_band(76.,81.,3.5,6.11)])
    naive_gap_formation=curved_band(73.25,76.,3.5,6.11)

    grid=get(TERRAIN)["grid"]
    old_va=source["native_va_substrate"]
    street_error=0.
    crest_edges=[[],[]]
    cross_heights=[]
    for i,(l,r) in enumerate(zip(*strips[1][:2])):
        section=[]
        for j in range(13):
            t=j/12
            k=lerp(l,r,t)
            y=macro_height(grid,k)
            old_y=old_va_at(k,old_va)
            street_error=max(street_error,abs(y-old_y))
            section.append((k[0],old_y,k[1]))
        cross_heights.append(section)
        if i in (0,len(cross_rows)-1):crest_edges[int(i>0)]=section
    assert street_error<.00004
    grades=[]
    ramp_rows=[]
    vertical_lips=[]
    for j,points in [(0,start),(2,end)]:
        left,right,_=strips[j]
        edge=old_edges[j//2]
        old_center=lerp(*edge,.5)
        old_slope=(edge[1][1]-edge[0][1])/math.dist(*map(xz,edge))
        old_axis=norm(sub(xz(edge[1]),xz(edge[0])))
        old_in=u if j==0 else mul(v,-1.)
        xyz=[]
        for i,(l,r) in enumerate(zip(left,right)):
            coords=[]
            for k in range(13):
                f=k/12
                xz0=lerp(l,r,f)
                rel=sub(xz0,xz(old_center))
                w=1-smooth(dot(rel,old_in)/2.50)
                old_plane=old_center[1]+old_slope*dot(rel,old_axis)
                target=macro_height(grid,xz0)
                coords.append((xz0[0],target+(old_plane-target)*w,xz0[1]))
            w0=math.dist(l,r)
            nominal=max(-.0175,min(.0175,(coords[-1][1]-coords[0][1])/w0))
            mid=coords[6][1]
            crosslimit=a if j==0 else b
            crossaway=mul(crossdir,-1.) if j==0 else crossdir
            clean=[]
            for k,(x,y,z) in enumerate(coords):
                flatten=smooth(dot(sub((x,z),crosslimit),crossaway)/.7)
                linear=mid+nominal*w0*(k/12-.5)
                clean.append((x,y+(linear-y)*flatten,z))
            coords=clean
            if i==(0 if j==0 else len(left)-1):
                coords=[lerp(edge[0],edge[1],f/12) for f in range(13)]
            xyz.append(coords)
        ramp_rows.append(xyz)
        # Nominal grade is continuous; join error measured against independently clipped native source.
        compare=xyz[-1] if j==0 else xyz[0]
        vertical_lips.append(max(math.dist(a,b) for a,b in zip(compare,crest_edges[j//2])))
        wv=max(abs(a[1]-b[1])/math.dist(xz(a),xz(b))*100 for r in xyz for a,b in zip(r,r[1:]))
        wg=max(abs(a[6][1]-b[6][1])/math.dist(xz(a[6]),xz(b[6]))*100 for a,b in zip(xyz,xyz[1:]))
        slope=max(derivative(*tri) for A,B in zip(xyz,xyz[1:]) for a,b,c,d in zip(A,A[1:],B,B[1:]) for tri in [(a,b,c),(b,c,d)])
        grades.append(dict(max_center_along_pct=wg,max_cross_pct=wv,max_triangle_pct=slope))
    assert max(vertical_lips)<.00004 and all(row["max_center_along_pct"]<5. and row["max_cross_pct"]<2. for row in grades), (grades,vertical_lips)
    assert all(row["max_triangle_pct"]<5.3 for row in grades),grades
    cross_rows_length=sum(math.dist(x,y) for rr in rows for x,y in zip(rr,rr[1:]))
    if native:
        native_ramps=[]
        sets=[]
        for xyz in ramp_rows:
            stride=list(range(0,len(xyz)-1,4))+[len(xyz)-1]
            selected=[[xyz[i][k] for k in [0,3,6,9,12]] for i in stride]
            faces=[t for a,b in zip(selected,selected[1:])
                   for p,q,r,s in zip(a,a[1:],b,b[1:])
                   for t in [(p,q,r),(q,s,r)]]
            band=union(polygon(list(map(xz,t))) for t in faces)
            assert band.IsValid()
            assert max(derivative(*t) for t in faces)<5.3
            assert max(abs(a[1]-b[1])/math.dist(xz(a),xz(b))*100
                       for rs in selected for a,b in zip(rs,rs[1:]))<2.
            assert max(abs(a[2][1]-b[2][1])/math.dist(xz(a[2]),xz(b[2]))*100
                       for a,b in zip(selected,selected[1:]))<5.
            native_ramps.append(selected)
            sets.append(band)
        existing=union(polygon(list(map(xz,t))) for t in old_va)
        old_asphalt=json.loads(Path("examples/breakwater_r74/n04_va_y04/n04-va-y04-grade.json").read_text())
        grade_existing=union(polygon(list(map(xz,t))) for t in old_asphalt["asphalt_triangle_faces"])
        overlaps=[s.Intersection(existing).GetArea() for s in sets]
        assert max(overlaps)<.00003 and all(s.Intersection(grade_existing).GetArea()<.00003 for s in sets)
        assert existing.Intersection(grade_existing).GetArea()<.00003
        native_clear=footprint_checks(union(sets),checks,12)
        assert native_clear[0][0]>.40
        def round_rows(rows):
            return [[[round(v,7) for v in p] for p in r] for r in rows]
        return {"scope":"DETACHED_CAPPED_SINGLE_OWNER_NO_LEDGER_CREDIT",
                "ramps":[round_rows(r) for r in native_ramps],
                "retained_native_va_faces":round_rows(old_va),
                "flush_edges":round_rows(crest_edges),
                "path_center_length_m":cross_rows_length,
                "asphalt_crossing_width_m":6.,
                "min_ogr_clearance_m":native_clear[0][0],
                "ogr_reservation_count":len(guards),
                "max_source_overlap_m2":max(overlaps)}
    return dict(status="PLAN_AND_DETACHED_NATIVE_SOURCE_ONLY", no_route_credit=True, no_additional_crossing_collider=True,
        original_n04_asphalt_overlap_m2=site.Intersection(keep_n04).GetArea(), native_walk_stations_s_m=[62.,81.],
        width_m=[min(widths),max(widths)], path_length_m=cross_rows_length, current_native_va_crossing_length_m=math.dist(a,b),
        crossing_clear_asphalt_m2=strips[1][2].GetArea(), mapped_reserves=len(guards), pavement_clearances_m=dict((k,d) for d,k in clear),
        construction_allowance_m=.12, construction_clearances_m=dict((k,d) for d,k in outer_clear),
        existing_west_verge_shared_area_to_replace_once_m2=site.Intersection(old_formation).GetArea(),
        rejected_naive_gap_formation_lamp_overlap_m2=naive_gap_formation.Intersection(guards["L-N04-03"]).GetArea(),
        old_asphalt_unmodified=True, cut_old_west_verge_only_s_m=[[62.,65.],[76.,81.]],
        maximum_source_va_grade_deviation_mm=1000*street_error, flush_edge_errors_mm=[d*1000 for d in vertical_lips],
        ramp_grades=grades, portal_3d=old_edges, existing_crossing_limit_3d=[[t[0],t[-1]] for t in crest_edges],
        held_existing_gate_unchanged=True, native_floor_install_or_swept_paths_unverified=True,
        path_centers_xz=[[[round(v,8) for v in p] for p in rr] for rr in rows],
        path_footprints_xz=[[[round(v,8) for v in p] for p in l+r[::-1]] for l,r,_ in strips])


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    p.add_argument("--native",action="store_true")
    args=p.parse_args()
    dest=(Path("examples/breakwater_r74/n04_va_y04_integrated/closed-path-grade.json") if args.native else QA)
    out=json.dumps(design(native=args.native),separators=(",",":"))+"\n"
    if args.verify:
        assert dest.read_text()==out
    else:
        dest.write_text(out)


if __name__=="__main__":
    main()
