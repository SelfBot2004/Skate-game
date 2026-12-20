"""Plan-only conservative guard screen for an eight-metre K3-25 interior."""
import json
import math

from w306_walk_screen import footprint_checks, get, hold_shapes, physical, polygon, reserve_geometry


def build():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    row=next(r for r in plan["items"] if r["id"]=="K3-25")
    a,b,c=row["points"][:3]
    assert (a,b,c,row["width"])==([-45.5,294],[-37.5,302.5],[-37.5,315],3.5)
    lo=math.dist(a,b)+1.25
    hi=lo+8.
    reserve,_,land=reserve_geometry()
    reserve.update({k:v[2] for k,v in hold_shapes(traffic).items()})
    for entry in plan["items"]:
        if entry["layer"] in ("paths","roads","skate_routes","parking_access"):
            shape=physical(entry)
            if shape is not None:
                reserve[entry["id"]]=shape
    reserve.pop(row["id"])
    guards=[(k,g,g.GetEnvelope()) for k,g in reserve.items()]
    def screen(x,z,xx,zz):
        ring=[(x,z),(xx,z),(xx,zz),(x,zz)]
        g=polygon(ring)
        near=footprint_checks(g,guards,8.)
        assert near and near[0][0]>=.4 and g.IsValid() and land.Contains(g)
        return dict(xz=ring,area_m2=g.GetArea(),nearest=[dict(id=k,clearance_m=d) for d,k in near])
    return dict(scope="HELD_SURVEY_PLAN_ONLY",path_id=row["id"],plan_chainage_m=[lo,hi],
                clear_width_m=3.5,guards_checked=len(guards),cap_locations_plan_m=[lo+.22,hi-.22],
                nominal=screen(-39.41,303.75,-35.59,311.75),
                conservative=screen(-39.5,302.5,-35.5,313.))


if __name__=="__main__":
    print(json.dumps(build(),indent=2))
