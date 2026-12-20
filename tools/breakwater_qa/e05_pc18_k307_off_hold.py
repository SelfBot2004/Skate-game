"""Plan-only coordinated half-metre-long K3-07 seam outside protected PC18."""
import json
import math
from pathlib import Path

from e05_pc18_k307_grade_coupon import gradient
from east_link_reservations import guards
from next_road_spans import get, line, polygon


def cell(grid, x, z):
    step=grid["step"]
    xx,zz=(x-grid["x_origin"])/step,(z-grid["z_origin"])/step
    i,j=math.floor(xx),math.floor(zz)
    xx,zz=xx-i,zz-j
    return i,j,xx,zz


def macro(grid, x, z):
    i,j,u,v=cell(grid,x,z)
    r=grid["rows_z_cols_x"]
    a,b,c,d=r[j][i],r[j][i+1],r[j+1][i],r[j+1][i+1]
    return a+(b-a)*u+(c-a)*v if u+v<=1 else d+(c-d)*(1-u)+(b-d)*(1-v)


def simplex(grid, p):
    i,j,u,v=cell(grid,p[0],p[2])
    return i,j,u+v<=1


def shape(*xyz):
    return polygon([(x,z) for x,_,z in xyz])


def audit():
    src=Path("docs/breakwater-docks/qa/e05-pc18-k307-grade-coupon.json")
    points=json.loads(src.read_text())["vertex_xyz_m"]
    grid=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]
    reserved=guards("E05",get("R7_2_Traffic_and_Detail_Register.json"))
    hold,path=reserved["PC18:1"],reserved["K3-07"]
    def exit_hold(a,b,clearance=0.):
        start=(a[0],a[2])
        crossing=line([start,(b[0],b[2])]).Intersection(hold)
        assert crossing.GetGeometryName()=="LINESTRING"
        x,z=max((p[:2] for p in crossing.GetPoints()),key=lambda p:math.dist(p,start))
        x+=clearance # local chord is +X; offset beyond the curved guard, not a survey move
        return (x,macro(grid,x,z),z)
    origin_a,origin_d=exit_hold(points[0],points[1]),exit_hold(points[3],points[2])
    clearance=.010
    a,d=exit_hold(points[0],points[1],clearance),exit_hold(points[3],points[2],clearance)
    b=(points[1][0],.535,points[1][2])
    gx,gz=gradient(a,b,d)
    x,z=points[2][0],points[2][2]
    c=(x,a[1]+gx*(x-a[0])+gz*(z-a[2]),z)
    dx,dz=c[0]-b[0],c[2]-b[2]
    span=math.hypot(dx,dz)
    def inward(p):
        x,z=p[0]+dz/span,p[2]-dx/span
        return (x,macro(grid,x,z),z)
    e,f=inward(b),inward(c)
    road,walk=shape(a,b,c,d),shape(b,e,f,c)
    assert road.IsValid() and walk.IsValid()
    road_tri,walk_tri=[(a,b,d),(b,c,d)],[(b,e,f),(b,f,c)]
    for footprint,triangles in [(road,road_tri),(walk,walk_tri)]:
        pair=[shape(*t) for t in triangles]
        assert pair[0].Intersection(pair[1]).GetArea()<1e-8
        assert pair[0].Union(pair[1]).SymmetricDifference(footprint).GetArea()<1e-8
    slope=lambda t:math.hypot(*gradient(*t))*100.
    all_grades=[slope(t) for t in road_tri+walk_tri]
    pin_faces=[simplex(grid,a),simplex(grid,d),simplex(grid,e),simplex(grid,f)]
    assert pin_faces[0]==pin_faces[1] and pin_faces[2]==pin_faces[3]
    assert max(all_grades)<5.3
    assert max(road.Intersection(path).GetArea(),walk.Difference(path).GetArea(),
               road.Intersection(walk).GetArea())<1e-8
    combined=road.Union(walk)
    overlaps={k:combined.Intersection(p).GetArea() for k,p in reserved.items()
              if combined.Intersects(p)}
    assert combined.Intersection(hold).GetArea()<1e-8
    assert combined.Distance(hold)>.005
    unoffset_lobe=shape(origin_a,b,c,origin_d).Intersection(hold).GetArea()
    assert unoffset_lobe>1e-8
    assert all(v<1e-8 for k,v in overlaps.items() if k!="K3-07"), overlaps
    return {"status":"PLAN_ONLY_LOCAL_OFF_HOLD_COUPON_NO_MOUNT_OR_CREDIT",
            "source":"exact previously captured E05 edge XY, OGR hold exit, and authored macro triangle-plane source",
            "scope":"0.225m lateral edge trial; no complete footway, side transitions, connection across PC18 or collision ownership established",
            "macro_pinned_road_entry_xyz_m":[a,d],"shared_boundary_xyz_m":[b,c],
            "macro_pinned_path_exit_xyz_m":[e,f],"macro_source_face_ids":pin_faces,
            "graded_band_areas_m2":{"road":road.GetArea(),"K3_07":walk.GetArea()},
            "triangle_grade_pct":{"road":all_grades[:2],"path":all_grades[2:]},
            "shared_boundary_length_m":span,"path_normal_run_m":1.,
            "PC18_untouched_offset_m":clearance,"PC18_minimum_ogr_clearance_m":combined.Distance(hold),
            "PC18_unoffset_chord_intrusion_m2":unoffset_lobe,
            "protected_checks":len(reserved),"intersection_area_m2":overlaps,
            "pc18_existing_macro_gap_from_unmounted_road_hard_end_m":[
                math.dist((a[0],a[2]),(points[0][0],points[0][2])),
                math.dist((d[0],d[2]),(points[3][0],points[3][2]))]}


if __name__=="__main__":
    print(json.dumps(audit(),indent=2,sort_keys=True))
