"""Exact atlas-plane L side arm, retained macro surface, no collider mutation."""
import json
import math
from pathlib import Path

from e05_pc18_k307_grade_coupon import gradient
from e05_pc18_k307_off_hold import macro
from w402_lower_extension_screen import CLEAR, context, footprint_checks, get, polygon, union

BASE=Path("docs/breakwater-docks/qa")
MINUS_SIDE=-4.5
S_ARM=6.75
STOP_S=7.97


def audit():
    data=json.loads((BASE/"w402-east-original-source.json").read_text())
    axes, v, _, guards, land=context()
    old=guards.pop("W402LowerFootway")
    w=(-v[1],v[0])
    grid=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]
    knots=data["knots_m"]
    held={vert["station_m"]:vert["xyz"] for f in data["triangles"]["Pavement"]
          for vert in f["v"] if vert["offset_m"]==-1.25}
    assert sorted(held)==knots and data["actual_native_cut_matches"]
    def nominal(s,u):
        return tuple(x+s*d+u*n for x,d,n in zip(axes,v,w))
    def vec(p,u):
        return tuple(x+u*n for x,n in zip(p,w))
    def xyz(p):
        return p[0],macro(grid,*p),p[1]
    outer=[vec((held[s][0],held[s][2]),-3.25) for s in knots]
    east=[nominal(S_ARM,MINUS_SIDE)]+outer
    west=[vec(p,-3.) for p in east]
    arm_quads=[polygon([west[i-1],west[i],east[i],east[i-1]]) for i in range(1,len(east))]
    arm=union([[west[i-1],west[i],east[i],east[i-1]] for i in range(1,len(east))])
    mouth=polygon(outer+[(held[s][0],held[s][2]) for s in reversed(knots)])
    # Both footprints share the exact outer polyline, not a second layer of floor.
    assert arm.IsValid() and mouth.IsValid() and arm.Intersection(mouth).GetArea()<1e-8
    assert arm.Intersection(old).GetArea()<1e-8
    planned=arm.Union(mouth)
    indexed=[(k,p,p.GetEnvelope()) for k,p in guards.items()]
    near=footprint_checks(planned,indexed,8.)
    assert near[0][0]>=CLEAR and land.Contains(planned)
    # Partition against the original terrain atlas planes. Assess full face gradient;
    # never infer adequacy from grade samples at the ends.
    x0,z0=grid["x_origin"],grid["z_origin"]
    step=grid["step"]
    xlo,xhi,zlo,zhi=arm.GetEnvelope()
    faces=[]
    for i in range(math.floor((xlo-x0)/step),math.floor((xhi-x0)/step)+1):
        for j in range(math.floor((zlo-z0)/step),math.floor((zhi-z0)/step)+1):
            x,z=x0+i*step,z0+j*step
            p,q,b,d=(x,z),(x+step,z),(x,z+step),(x+step,z+step)
            for side,t in enumerate(((p,q,b),(d,b,q))):
                tile=polygon(t)
                for quad in arm_quads:
                    cut=tile.Intersection(quad)
                    if cut.GetArea()<1e-10: continue
                    assert cut.GetGeometryName()=="POLYGON"
                    ring=[p[:2] for p in cut.GetGeometryRef(0).GetPoints()][:-1]
                    for j0 in range(2,len(ring)):
                        tri=[ring[0],ring[j0-1],ring[j0]]
                        if polygon(tri).GetArea()<1e-10: continue
                        world=[xyz(p) for p in tri]
                        faces.append({"source_cell":[i,j,side],"xyz":world,
                                      "grade_ratio":math.hypot(*gradient(*world))})
    split=union([[(p[0],p[2]) for p in f["xyz"]] for f in faces])
    assert split.SymmetricDifference(arm).GetArea()<1e-8
    # Source plane breaks across the exact mouth join. Insert these knots into
    # the adjacent mouth perimeter so retained macro and emitted side share a line.
    crossings=[]
    for t0,t1 in zip(outer,outer[1:]):
        for z in (0,1,2):
            eval_axis=(lambda p:p[z]) if z<2 else (lambda p:p[0]+p[1])
            lo,hi=eval_axis(t0),eval_axis(t1)
            xbase=(x0,z0,x0+z0)[z]
            if abs(hi-lo)<1e-12: continue
            for n in range(math.floor((min(lo,hi)-xbase)/step)+1,
                           math.ceil((max(lo,hi)-xbase)/step)):
                u=(xbase+n*step-lo)/(hi-lo)
                crossings.append(xyz(tuple(x+u*(y-x) for x,y in zip(t0,t1))))
    max_grade=max(f["grade_ratio"] for f in faces)
    assert max_grade<.053
    # No new guard is authorized here. Exact location supplied to native tester.
    stops=[xyz(nominal(STOP_S,u)) for u in (-7.5,-6.,-4.5)]
    return {"scope":"FULL_WIDTH_ARM_PLAN_ONLY_RETAIN_MACRO_NO_YET_MOUNTED_L_JOIN",
            "arm_station_m":[S_ARM,knots[-1]],"arm_offset_m":[-7.5,-4.5],
            "clear_width_m":3.,"guard_count":len(guards),"nearest_guards_m":dict((k,d) for d,k in near[:8]),
            "arm_area_m2":arm.GetArea(),"mouth_area_m2":mouth.GetArea(),
            "old_pavement_envelope_arm_overlap_m2":arm.Intersection(old).GetArea(),
            "merged_xz_area_m2":planned.GetArea(),"actual_macro_max_face_grade_pct":max_grade*100.,
            "arm_faces":faces,"exact_mouth_outer_rings_xyz":list(map(xyz,outer)),
            "extra_macro_plane_boundary_pins_xyz":crossings,
            "candidate_stop_s_m":STOP_S,"candidate_stop_span_xyz":stops,
            "limitations":"Macro arm face plan only; longitudinal ends of the graded mouth still need graded returns or physical exclusion and native support/stop comparisons."}


if __name__=="__main__":
    print(json.dumps(audit(),indent=2,sort_keys=True))
