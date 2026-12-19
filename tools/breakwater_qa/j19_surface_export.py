"""Export the opt-in, inward-capped J19 grade pad as regioned Godot triangles."""
import argparse
import hashlib
from functools import lru_cache
import json
import math
from pathlib import Path

from osgeo import ogr
from j17_preflight import get, polygon
from j17_turn_screen import add, dot
from j19_mini_preflight import box, union
from j19_shared_grade import SOURCE, WITNESS, TARGET, fit_portals, launch_profiles, plane, field, lerp, nominal_crown
from junction_crossing_dependencies import plan_shapes

SURFACE=Path("examples/breakwater_r74/j19_shared/j19-surface.json")
QA=Path("docs/breakwater-docks/qa/j19-surface-export.json")
EAST_SURFACE=Path("examples/breakwater_r74/j19_connection/j19-east-joined-surface.json")
EAST_QA=Path("docs/breakwater-docks/qa/j19-east-joined-export.json")
PORTAL_INSET=1.30
GRID=.32
TOL=1e-9
WIDTHS={"Carriageway":0.,"LeftKerbToe":.029,"LeftKerb":.16,"LeftFootway":1.96,"Feather":2.61}
TERRAIN="Breakwater_Docks_R7_1_Terrain_and_Levels.json"


def pnt(x):
    p=ogr.Geometry(ogr.wkbPoint)
    p.AddPoint_2D(*x)
    return p


def points(g):
    return [(x,z) for x,z in g.GetPoints()]


def ring(g):
    if g.GetGeometryName()!="POLYGON" or g.GetGeometryCount()!=1:
        raise ValueError("Expected one convex-cell polygon with no holes")
    return points(g.GetGeometryRef(0))[:-1]


def ring_sets(g):
    if g.GetGeometryName()=="POLYGON":
        if not g.IsEmpty():yield ring(g)
    elif g.GetGeometryName() in ("GEOMETRYCOLLECTION","MULTIPOLYGON"):
        for part in g:yield from ring_sets(part)


def cross(a,b,c):
    return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])


def nearest(p,a,b):
    d=add(b,a,-1)
    den=dot(d,d)
    if not den:return math.dist(a,p),a,0.
    t=min(1.,max(0.,dot(add(p,a,-1),d)/den))
    q=add(a,d,t)
    return math.dist(q,p),q,t


def edges(r):
    return list(zip(r,r[1:]+r[:1]))


def area(r):
    return sum(cross(r[0],b,c) for b,c in zip(r[1:],r[2:]))*.5


def insert(r,pins):
    result=[]
    for a,b in edges(r):
        result.append(a)
        matches=[]
        for v in pins:
            d,_,t=nearest(v,a,b)
            if d<2e-8 and 1e-7<t<1-1e-7:
                matches.append((t,v))
        result.extend(v for _,v in sorted(set(matches)))
    return result


def ears(r):
    if area(r)<0.:r=r[::-1]
    # Retain collinear interface pins by rejecting diagonals through them.
    # Near-identical GEOS vertices carry no independent surveyed edge.
    r=[p for i,p in enumerate(r) if math.dist(p,r[i-1])>2e-8]
    while len(r)>3:
        for k,b in enumerate(r):
            a,c=r[k-1],r[(k+1)%len(r)]
            if cross(a,b,c)<=TOL:continue
            if any(min(cross(a,b,p),cross(b,c,p),cross(c,a,p))>=-1e-11
                   for i,p in enumerate(r) if i not in {k,(k-1)%len(r),(k+1)%len(r)}):
                continue
            yield (a,b,c)
            del r[k]
            break
        else:
            if abs(area(r))<3e-8:return
            raise ValueError(f"Untriangulatable clipped cell {r}")
    if len(r)==3 and area(r)>5e-10:yield tuple(r)


def macro_height(grid,p):
    step=grid["step"]
    x,z=( (v-grid[o])/step for v,o in zip(p,("x_origin","z_origin")) )
    ix,iz=math.floor(x),math.floor(z)
    x,z=x-ix,z-iz
    rows=grid["rows_z_cols_x"]
    a,b,c,d=(rows[iz][ix],rows[iz][ix+1],rows[iz+1][ix],rows[iz+1][ix+1])
    return a+(b-a)*x+(c-a)*z if x+z<=1 else d+(c-d)*(1.-x)+(b-d)*(1.-z)


def lattice_perimeter(r,g):
    pins=[]
    # Existing macro is piecewise linear on z, x and x+z grid edges.
    for a,b in edges(r):
        for x,y,o in ((a[0],b[0],g["x_origin"]),(a[1],b[1],g["z_origin"]),
                      (sum(a),sum(b),g["x_origin"]+g["z_origin"])):
            if abs(y-x)<=TOL:continue
            for k in range(math.floor((min(x,y)-o)/g["step"])+1,math.ceil((max(x,y)-o)/g["step"])):
                t=(o+k*g["step"]-x)/(y-x)
                if 1e-7<t<1.-1e-7:pins.append(add(a,add(b,a,-1.),t))
    return pins


def derivative(a,b,c):
    dx,dz=add((b[0],b[2]),(a[0],a[2]),-1.)
    ex,ez=add((c[0],c[2]),(a[0],a[2]),-1.)
    ry,s_y=b[1]-a[1],c[1]-a[1]
    det=dx*ez-dz*ex
    return 100.*math.hypot((ry*ez-dz*s_y)/det,(dx*s_y-ry*ex)/det)


def export(east_join=False,north_join=False,south_join=False):
    joined={name for name,use in (("east",east_join),("north",north_join),("south",south_join)) if use}
    prior=json.loads(SOURCE.read_text())
    witnesses=json.loads(WITNESS.read_text())
    settings=json.loads(TARGET.read_text())["preferred"]
    assert settings["fillet_m"]==2 and settings["blend_m"]==8
    native=fit_portals(prior,witnesses)
    # Source field includes every original portal pin; only physical pad
    # is clipped. Keep old CP22 / heavy-batch road collision owners intact.
    z_asphalt=field(launch_profiles(native),plane(native),8.)
    j=next(q["point_xz"] for q in get("R7_2_Traffic_and_Detail_Register.json")["junctions"] if q["id"]=="J19")
    keep,trim=None,None
    for name,(p,t,*_) in native.items():
        domain=box(p,t,0.,100.,100.)
        inset=box(p,t,0. if name in joined else PORTAL_INSET,100.,100.)
        keep=domain if keep is None else keep.Intersection(domain)
        trim=inset if trim is None else trim.Intersection(inset)
    core=union(box(p,t,0.,math.dist(p,j)+2.,3.5) for p,t,*_ in native.values()).Intersection(keep)
    full=core.Buffer(2.,32).Buffer(-2.,32).Union(core).Intersection(keep)
    assert abs(full.GetArea()-settings["asphalt_area_m2"])<.00011
    layers={k:(full if v==0. else full.Buffer(v,32)).Intersection(trim) for k,v in WIDTHS.items()}
    asphalt=layers["Carriageway"]
    formation=layers["Feather"]
    assert formation.IsValid() and asphalt.IsValid()
    outer=ring(formation)
    base=get(TERRAIN)["grid"]
    pins=lattice_perimeter(outer,base)
    macro_boundary=insert(outer,pins)
    supports=edges(ring(full))

    @lru_cache(maxsize=50000)
    def cross_section(p):
        samples=sorted(nearest(p,*e)[:2] for e in supports)
        d=samples[0][0]
        exact=z_asphalt(samples[0][1])
        pairs=[(max(0.,1.-(dd-d)/.30)**2,xy) for dd,xy in samples if dd<d+.30]
        softened=sum(w*z_asphalt(xy) for w,xy in pairs)/sum(w for w,_ in pairs)
        return d,exact,softened

    @lru_cache(maxsize=10000)
    def walk_node(ix,iz):
        d,_,softened=cross_section((ix*GRID,iz*GRID))
        # Extend a smooth walk field to the entire master lattice cell.
        # The geometric region later trims this plane, so tin-thin clip
        # faces retain the same derivative rather than invent a spike.
        return softened+.12+.015*(min(1.96,max(.16,d))-.16)

    def walk_plane(p):
        x,zz=p[0]/GRID,p[1]/GRID
        ix,iz=math.floor(x),math.floor(zz)
        x,zz=x-ix,zz-iz
        a,b,c,d=(walk_node(ix,iz),walk_node(ix+1,iz),walk_node(ix+1,iz+1),walk_node(ix,iz+1))
        return (a+(b-a)*x+(c-b)*zz) if x>=zz else (a+(c-d)*x+(d-a)*zz)

    def isolated_z(p):
        # Do not interpolate the entire profile over the steep designed
        # 29mm kerb toe; the visible asphalt crown remains its own layer.
        if full.Contains(pnt(p)):return z_asphalt(p)
        d,exact,_=cross_section(p)
        if d<=1e-8:return exact
        walk=walk_plane(p)
        if d<.029:return exact+(walk-exact)*d/.029
        if d<=1.96:return walk
        t=min(1.,max(0.,(d-1.96)/.65))
        t=t*t*(3.-2.*t)
        return (1.-t)*walk+t*macro_height(base,p)

    east_p,east_t,east_n,east_h,east_d=native["east"]
    old_offsets=[-6.11,-5.46,-3.66,-3.529,-3.50,-1.85,-.24,0.,.24,1.85,3.50,3.529,3.66,5.46,6.11]
    def old_analytic(u):
        w=abs(u)
        floor=east_h[0.]-nominal_crown(3.5)
        if w<=3.5:return east_h[0.]-nominal_crown(w)
        if w<=3.529:return floor+.12*(w-3.5)/.029
        if w<=3.66:return floor+.12
        if w<=5.46:return floor+.12+.015*(w-3.66)
        return macro_height(base,add(east_p,east_n,u))
    old_ys=[old_analytic(u) for u in old_offsets]
    def north_analytic(u):
        w=abs(u)
        c=native["north"][3][0.]
        edge=c-nominal_crown(3.5)
        if w<=3.5:return c-nominal_crown(w)
        if w<=3.529:return edge+.12*(w-3.5)/.029
        if w<=3.66:return edge+.12
        if w<=5.46:return edge+.12+.015*(w-3.66)
        return macro_height(base,add(native["north"][0],native["north"][2],u))
    north_heights=[north_analytic(u) for u in old_offsets]
    def south_analytic(u):
        w=abs(u)
        c=native["south"][3][0.]
        edge=c-nominal_crown(3.5)
        if w<=3.5:return c-nominal_crown(w)
        if w<=3.529:return edge+.12*(w-3.5)/.029
        if w<=3.66:return edge+.12
        if w<=5.46:return edge+.12+.015*(w-3.66)
        return macro_height(base,add(native["south"][0],native["south"][2],u))
    south_heights=[south_analytic(u) for u in old_offsets]
    def z(p):
        source=isolated_z(p)
        if south_join:
            origin,inward,lateral,_,grade=native["south"]
            rel=add(p,origin,-1.)
            dd=max(0.,dot(rel,inward))
            if dd<1.3:
                u=max(-6.11,min(6.11,dot(rel,lateral)))
                old=lerp(old_offsets,south_heights,u)+dd*lerp(sorted(grade),[grade[v] for v in sorted(grade)],u)
                r=dd/1.3
                w=r*r*(3.-2.*r)
                return (1.-w)*old+w*source
        if north_join:
            origin,inward,lateral,_,grade=native["north"]
            rel=add(p,origin,-1.)
            dd=max(0.,dot(rel,inward))
            if dd<1.3:
                u=max(-6.11,min(6.11,dot(rel,lateral)))
                old=lerp(old_offsets,north_heights,u)+dd*lerp(sorted(grade),[grade[v] for v in sorted(grade)],u)
                r=dd/1.3
                w=r*r*(3.-2.*r)
                return (1.-w)*old+w*source
        if not east_join:return source
        rel=add(p,east_p,-1.)
        d=max(0.,dot(rel,east_t))
        if d>=1.3:return source
        u=max(-6.11,min(6.11,dot(rel,east_n)))
        measured=lerp(old_offsets,old_ys,u)+d*lerp(sorted(east_d),[east_d[v] for v in sorted(east_d)],u)
        t=d/1.3
        blend=t*t*(3.-2.*t)
        return (1.-blend)*measured+blend*source

    portal_rows={}
    for name,(p,t,n,h,signed) in native.items():
        inset=0. if name in joined else PORTAL_INSET
        preview=add(p,t,inset)
        row=prior["native_portals"][name]
        portal_rows[name]=dict(xz=p,preview_xz=preview,inward_xz=t,right_xz=n,
                               road=row["road"],chainage_m=row["chainage"],
                               old_caps_chainage_m=row["native_caps"],inset_m=inset,
                               asphalt_half_m=3.5,formation_half_m=6.11,
                               height_samples=[{"u_m":u,"original_y_m":h[u],"inward_slope":signed[u],
                                                "preview_y_m":round(z(add(preview,n,u)),8)}
                                               for u in sorted(h)])
        if name in joined:pins.extend(add(preview,n,u) for u in old_offsets)
        pins.extend(add(preview,n,u) for u in [-6.11,-5.46,-5.45,-4.56,-3.67,-3.66,-3.529,-3.5,-3.45,
                                              -1.75,0.,1.75,3.45,3.5,3.529,3.66,3.67,4.56,5.45,5.46,6.11])
    sections={}
    child=None
    for k,v in layers.items():
        sections[k]=v if child is None else v.Difference(child)
        child=v
    lo,hi,down,up=formation.GetEnvelope()
    regions={k:{"vertices":[]} for k in sections}
    support_cache={}
    areas={k:0. for k in sections}
    slopes={k:0. for k in sections}
    node_areas={}
    raw_hash=hashlib.sha256()
    microscopic_drop_m2=0.

    def xyz(p):
        pos=tuple(round(v,9) for v in p)
        if pos not in support_cache:support_cache[pos]=[round(pos[0],8),round(z(pos),8),round(pos[1],8)]
        return support_cache[pos]

    for ix in range(math.floor(lo/GRID),math.ceil(hi/GRID)):
        for iz in range(math.floor(down/GRID),math.ceil(up/GRID)):
            x,v=ix*GRID,iz*GRID
            a,b,c,d=(x,v),(x+GRID,v),(x+GRID,v+GRID),(x,v+GRID)
            for cell in (polygon([a,b,c]),polygon([a,c,d])):
                if not formation.Intersects(cell):continue
                for k,section in sections.items():
                    for r in ring_sets(section.Intersection(cell)):
                        if abs(area(r))<TOL:continue
                        for face in ears(insert(r,pins)):
                            points3=[xyz(q) for q in face]
                            twice_area=cross(*[(p[0],p[2]) for p in points3])
                            if south_join and 1e-9<=twice_area<4e-8:
                                # Nested clipped arc/pin duplicates smaller than
                                # 0.02mm² are not representable reliable floors.
                                microscopic_drop_m2+=twice_area*.5
                                continue
                            if twice_area<1e-9:continue
                            regions[k]["vertices"].extend(points3)
                            areas[k]+=area(list(face))
                            slopes[k]=max(slopes[k],derivative(*points3))
                            for p in points3:
                                node_areas.setdefault((p[0],p[2]),set()).add(k)
                            raw_hash.update(json.dumps(points3,separators=(",",":")).encode())
    nearest_guards=sorted((formation.Distance(g),k,l) for k,l,g in plan_shapes(get("Breakwater_Docks_Masterplan_R7_1.json")) if k not in {"E03","E05"})
    if nearest_guards[0][0]<.40:raise ValueError(f"Protected plan collision {nearest_guards[:4]}")
    for k in sections:
        if abs(areas[k]-sections[k].GetArea())>2e-5:
            raise ValueError(f"Coverage mismatch {k}: {areas[k]} vs {sections[k].GetArea()}")
    peak={}
    step=.25
    bowls=[]
    for ix in range(math.ceil(lo/step),math.floor(hi/step)+1):
        for iz in range(math.ceil(down/step),math.floor(up/step)+1):
            point=(ix*step,iz*step)
            if not asphalt.Contains(pnt(point)):continue
            y=z_asphalt(point)
            neighbors=[add(point,(a*step,b*step)) for a,b in [(-1,-1),(-1,0),(-1,1),(0,-1),(0,1),(1,-1),(1,0),(1,1)]]
            if all(asphalt.Contains(pnt(q)) for q in neighbors):
                dz=min(z_asphalt(q)-y for q in neighbors)
                if dz>1e-5:bowls.append((round(dz*1000.,6),point))
    seam_rows=[(p,t,n,h,s) for p,t,n,h,s in native.values()]
    seam=max(abs(z_asphalt(add(p,n,u))-h[u]) for p,t,n,h,s in seam_rows for u in h if abs(u)<=3.45)
    surface=dict(status="CLOSED_J19_ALL_THREE_PORTAL_JOIN" if south_join else "CLOSED_J19_E05_E03_NORTH_JOIN" if north_join else "CLOSED_J19_E05_SINGLE_PORTAL_JOIN" if east_join else "CLOSED_J19_SHARED_GRADE_PAD_ONLY",preview_inset_m=PORTAL_INSET,
                 winding="X_Z_CCW_GODOT_CLOCKWISE_TOP",formation_xz=macro_boundary,portals=portal_rows,
                 regions=regions)
    proof=dict(status="GEOMETRY_CANDIDATE_ONLY_NO_NATIVE_OR_DRAINAGE_APPROVAL",
               reference_untrimmed_asphalt_m2=round(full.GetArea(),6),
               custom_pad_area_m2=round(formation.GetArea(),6),
               source_grid_step_m=GRID,preview_portal_inset_m=PORTAL_INSET,
               original_native_profile_fit_mm=round(seam*1000.,9),
               max_macro_boundary_sample_mm=round(max(abs(z(p)-macro_height(base,p)) for p in outer
                                                      if all(dot(add(p,q,-1.),t)>PORTAL_INSET+.001 for q,t,*_ in native.values()))*1000.,8),
               nearest_protected_m={k:round(d,6) for d,k,_ in nearest_guards[:10]},
               region_areas_m2={k:round(v,7) for k,v in areas.items()},
               region_triangle_counts={k:len(v["vertices"])//3 for k,v in regions.items()},
               region_max_triangle_grade_pct={k:round(v,6) for k,v in slopes.items()},
               welded_material_interface_nodes=sum(len(x)>1 for x in node_areas.values()),
               asphalt_strict_interior_minimum_samples=len(bowls),
               asphalt_strict_interior_deepest_local_minimum=sorted(bowls,reverse=True)[:5],
               asphalt_low_min_scan_step_m=step,
               triangle_sha256=raw_hash.hexdigest())
    if east_join:
        proof["east_portal_retained_mesh_curve_max_delta_mm"]=round(1000*max(abs(z(add(east_p,east_n,u))-y) for u,y in zip(old_offsets,old_ys)),8)
        proof["east_portal_retained_section_offsets_m"]=old_offsets
        proof["east_inward_old_taper_removed_only_m"]=[11.,12.25]
    if north_join:
        proof["north_portal_retained_mesh_curve_max_delta_mm"]=round(1000*max(abs(z(add(native["north"][0],native["north"][2],u))-y) for u,y in zip(old_offsets,north_heights)),8)
        proof["north_inward_E03_taper_replaced_only_m"]=[69.75,71.]
    if south_join:
        proof["south_portal_retained_mesh_curve_max_delta_mm"]=round(1000*max(abs(z(add(native["south"][0],native["south"][2],u))-y) for u,y in zip(old_offsets,south_heights)),8)
        proof["filtered_numerical_sliver_area_m2"]=round(microscopic_drop_m2,12)
        proof["south_inward_E03_taper_replaced_only_m"]=[88.25,89.5]
    return surface,proof


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    p.add_argument("--east-join",action="store_true")
    p.add_argument("--north-join",action="store_true",help="also connect already staged E03 West at J19")
    p.add_argument("--south-join",action="store_true",help="compose all three previously staged J19 arms")
    a=p.parse_args()
    s,d=export(a.east_join or a.north_join or a.south_join,a.north_join or a.south_join,a.south_join)
    if a.south_join:
        paths=(Path("examples/breakwater_r74/j19_three_arm/j19-three-arm-surface.json"),Path("docs/breakwater-docks/qa/j19-three-arm-export.json"))
    elif a.north_join:
        a.east_join=False
        paths=(Path("examples/breakwater_r74/j19_north_join/j19-north-joined-surface.json"),Path("docs/breakwater-docks/qa/j19-north-joined-export.json"))
    else:
        paths=(EAST_SURFACE if a.east_join else SURFACE,EAST_QA if a.east_join else QA)
    data=[(paths[0],json.dumps(s,separators=(",",":"))+"\n"),(paths[1],json.dumps(d,indent=2,sort_keys=True)+"\n")]
    if a.verify:
        for f,payload in data:
            if f.read_text()!=payload:raise SystemExit(f"J19 shared surface evidence changed: {f}")
    else:
        for f,payload in data:f.write_text(payload)
    print(data[1][1],end="")

if __name__=="__main__":main()
