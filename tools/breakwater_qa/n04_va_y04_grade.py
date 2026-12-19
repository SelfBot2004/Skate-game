"""Exact held N04/VA-Y04 asphalt grading prototype; no road or footway installation."""
import argparse
import json
import math
from pathlib import Path
from j17_preflight import authored_at
from j19_surface_export import lattice_perimeter, macro_height, derivative, nearest, union, polygon
from road_followup_audit import reserve_geometry, mk_index, footprint_checks, get

DIR = Path("examples/breakwater_r74/n04_va_y04")
SEED = Path("examples/breakwater_r74/va_y04/VA_Y04.json")
TERRAIN = "Breakwater_Docks_R7_1_Terrain_and_Levels.json"
ROAD_RUN = [65., 76.]
WIDTHS = [-3.5, -1.75, -.24, 0., .24, 1.75, 3.5]
EXPECTED_FRESH = [[65., 67.75], [73.25, 76.]]


def sub(a,b): return tuple(x-y for x,y in zip(a,b))
def add(a,b): return tuple(x+y for x,y in zip(a,b))
def mul(a,t): return tuple(x*t for x in a)
def dot(a,b): return sum(x*y for x,y in zip(a,b))
def lerp(a,b,t): return add(a,mul(sub(b,a),t))
def norm(a): return mul(a,1/math.hypot(*a))
def cross(a,b,c):
    p,q=sub(b,a),sub(c,a)
    return p[0]*q[1]-p[1]*q[0]


def invert(f,value,a,b):
    assert f(a)-1e-7 <= value <= f(b)+1e-7
    for _ in range(48):
        m=(a+b)/2
        if f(m)<value:a=m
        else:b=m
    return (a+b)/2


def smooth(x):
    x=min(1.,max(0.,x))
    return x*x*(3-2*x)


def build():
    ledger=json.loads(Path("docs/breakwater-docks/qa/road-link-pass-progress.json").read_text())
    remaining=next(r["unbuilt_intervals_s_m"] for r in ledger["remaining_by_road"] if r["road"]=="N04")
    assert all(pair in remaining for pair in EXPECTED_FRESH)
    native_portals=json.loads((DIR/"n04-source-portals.json").read_text())
    profile=mk_index()["N04"]["profile"]
    correction=next(r for r in get("R7_3_Whole_Map_Corrections.json")["vehicle_apron_connectors"] if r["id"]=="VA-Y04")
    seed=json.loads(SEED.read_text())
    assert correction["points"]==[seed["source_road_anchor_xz"],seed["mouth_xz"]] and correction["width"]==seed["width_m"]==6
    _,a,b,_=map(tuple,seed["corridor_outline_xz"])
    grid=get(TERRAIN)["grid"]
    direction=norm(sub(seed["source_road_anchor_xz"],seed["mouth_xz"]))
    cross_va=(-direction[1],direction[0])
    a0,b0=dot(a,cross_va),dot(b,cross_va)
    assert math.isclose(b0-a0,6,abs_tol=1e-8)

    def native_pin(s,u):
        return native_portals[f"{s:.0f}"][f"{u:.2f}"] if s in ROAD_RUN and u in WIDTHS else None

    def road_xz(s,u):
        pin=native_pin(s,u)
        if pin:return pin[0],pin[2]
        c,_=authored_at(profile,s)
        p,q=(authored_at(profile,t)[0] for t in (s-.12,s+.12))
        n=norm((p[1]-q[1],q[0]-p[0]))
        return add(c,mul(n,u))
    lateral=lambda s: dot(road_xz(s,3.5),cross_va)
    sa,sb=(invert(lateral,v,*ROAD_RUN) for v in (a0,b0))
    assert 65.5<sa<sb<75
    def grade(s,u):
        base=authored_at(profile,s)[1]
        x=abs(u)
        crown=.02*(x*x/.48 if x <.24 else x-.12)
        if u<=0:return base-crown
        from_portals=smooth((s-65)/(sa-65))*smooth((76-s)/(76-sb))
        return base-crown*(1-from_portals)+.006*x*from_portals
    def road(s,u):
        pin=native_pin(s,u)
        if pin:return tuple(pin)
        x,z=road_xz(s,u)
        return x,grade(s,u),z
    def t_for(s):return (lateral(s)-a0)/6
    cap_pins={0.,1.}
    # Same breaklines as the authoritative triangle raster, not a bilinear
    # approximation. The seam remains exact even between the sampled rows.
    for p in lattice_perimeter([a,b],grid):
        _,_,t=nearest(p,a,b); cap_pins.add(t)
    ca={invert(lateral,a0+t*6,*ROAD_RUN) for t in cap_pins}
    sa,sb=min(ca),max(ca)
    rows=sorted(ca|{65.+i*.25 for i in range(45)})
    rows=[s for i,s in enumerate(rows) if s in ca or all(abs(s-ss)>.01 for ss in ca)]
    assert rows[0]==65. and rows[-1]==76.
    mouth=[s for s in rows if sa-1e-8<=s<=sb+1e-8]

    def branch(s,step):
        cap=lerp(a,b,t_for(s))
        road_e=road_xz(s,3.5)
        r=step/12.
        x,z=lerp(cap,road_e,r)
        y0=macro_height(grid,cap)
        y1=grade(s,3.5)
        # Span is short; choose monotone connector grade instead of a
        # synthetic lip. C0 exact at both interfaces; grade breaks measured.
        return x,y0+(y1-y0)*r,z

    triangles=[]
    pieces=[]
    def grid_tri(rows):
        tr=[]
        for r0,r1 in zip(rows,rows[1:]):
            for x,y,z,w in zip(r0,r0[1:],r1,r1[1:]):
                for p in [(x,y,w),(x,w,z)]:
                    ring=[(q[0],q[2]) for q in p]
                    c=cross(*ring)
                    assert abs(c)>1e-8
                    tr.append(p if c>0 else p[::-1])
        triangles.extend(tr)
        pieces.append(tr)
    grid_tri([[road(s,u) for u in WIDTHS] for s in rows])
    grid_tri([[branch(s,i) for i in range(13)] for s in mouth])
    assert max(math.dist(branch(s,12),road(s,3.5)) for s in mouth)<1e-9

    road_ring=([road_xz(s,3.5) for s in rows]+[road_xz(76.,u) for u in WIDTHS[-2:0:-1]]
               +[road_xz(s,-3.5) for s in rows[::-1]]+[road_xz(65.,u) for u in WIDTHS[1:-1]])
    # The outer VA boundary lies on surveyed parallel lines exactly 6m apart.
    va_ring=[road_xz(s,3.5) for s in mouth]+[b,a]
    road_shape,va_shape=polygon(road_ring),polygon(va_ring)
    # Shared boundary points are constructed identically from the same stations.
    plan=road_shape.Union(va_shape)
    assert plan.IsValid() and plan.GetGeometryName()=="POLYGON" and plan.GetGeometryCount()==1
    assert abs(road_shape.GetArea()+va_shape.GetArea()-plan.GetArea())<1e-8
    area_tri=sum(abs(cross(*[(v[0],v[2]) for v in tr]))/2 for tr in triangles)
    assert math.isclose(area_tri,plan.GetArea(),abs_tol=1e-8)
    common,wide,land=reserve_geometry()
    guards=common|wide["N04"]
    guards.pop("N04")
    distances=footprint_checks(plan,[(k,g,g.GetEnvelope()) for k,g in guards.items()],10)
    assert land.Contains(plan) and all(d>=.4 for d,_ in distances),distances
    raw_grade=[max(derivative(*tr) for tr in it) for it in pieces]
    assert raw_grade[0]<7.5 and raw_grade[1]<5.,raw_grade
    gate_edges=[]
    for s in ROAD_RUN:
        c=road(s+(.22 if s==65 else -.22),0.)
        left=road_xz(s,3.5);right=road_xz(s,-3.5)
        gate_edges.append((c,norm(sub(left,right)),7.10))
    center=lerp(a,b,.5); stop=add(center,mul(direction,.16))
    gate_edges.append(((stop[0],macro_height(grid,center),stop[1]),cross_va,6.10))
    caps=[]
    for point,axis,width in gate_edges:
        ctr=(point[0],point[2])
        off=mul(axis,width/2)
        edge=(axis[1]*.08,-axis[0]*.08)
        caps.append(polygon([sub(sub(ctr,off),edge),add(sub(ctr,off),edge),
                             add(add(ctr,off),edge),sub(add(ctr,off),edge)]))
    occupation=union([road_shape,va_shape]+caps)
    exact_guards=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    caps_with_asphalt_clear=footprint_checks(occupation,exact_guards,10)
    assert occupation.IsValid() and land.Contains(occupation) and all(d>=.4 for d,_ in caps_with_asphalt_clear)
    native_cap_vertices=[branch(s,0) for s in mouth]
    # Three samples in every exposed cap edge are sufficient because every
    # intersecting macro breakline has its own vertex.
    portal_height_error=max(abs(macro_height(grid,(v[0],v[2]))-v[1])
           for x,y in zip(native_cap_vertices,native_cap_vertices[1:])
           for v in (lerp(x,y,.12),lerp(x,y,.5),lerp(x,y,.88)))
    assert portal_height_error<1e-8
    q=dict(status="HELD_NATIVE_ASPHALT_KERNEL_ONLY", asphalt_triangle_faces=triangles, cap_specs=gate_edges,
           n04_road_portals=[ [road(s,u) for u in WIDTHS] for s in ROAD_RUN ],
           retained_va_macro_portal=[branch(s,0) for s in mouth], shared_branch_seam=[road(s,3.5) for s in mouth])
    proof=dict(status=q["status"], no_road_credit=True, measured_full_widths_m={"N04":7.,"VA-Y04":b0-a0},
               new_hard_s_m=EXPECTED_FRESH, checked_reserves=len(guards), exact_triangle_count=len(triangles),
               exact_asphalt_m2=plan.GetArea(), branch_mouth_s_m=[sa,sb], projected_triangle_max_grade_pct=raw_grade,
               n04_negative_half_crown_unchanged=True, max_va_source_portal_gap_m=portal_height_error,
               guarded_caps_with_pavement_clearances_m={k:d for d,k in caps_with_asphalt_clear},
               clearances_m={k:d for d,k in distances},
               retained_walk_clearances_m={k:occupation.Distance(guards[k]) for k in ("W3-06","K3-26")},
               existing_va_gate_unmodified=True, footway_and_swept_paths_unvalidated=True,
               portal_levels_m={"N04_s65_midline":road(65.,0.)[1],"N04_s76_midline":road(76.,0.)[1],
                   "VA_Y04_retained_edge_north":macro_height(grid,a),"VA_Y04_retained_edge_south":macro_height(grid,b),
                   "VA_Y04_surveyed_gate_center":macro_height(grid,tuple(seed["mouth_xz"]))})
    return q,proof


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    options=p.parse_args()
    for dest,data in zip((DIR/"n04-va-y04-grade.json",Path("docs/breakwater-docks/qa/n04-va-y04-grade-plan.json")),build()):
        value=json.dumps(data,separators=(",",":"))+"\n" if dest.parent==DIR else json.dumps(data,indent=2)+"\n"
        if options.verify:
            assert dest.read_text()==value,dest
        else:
            dest.write_text(value)

if __name__=="__main__":
    main()
