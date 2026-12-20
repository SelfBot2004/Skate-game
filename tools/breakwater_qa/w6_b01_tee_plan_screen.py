"""Read-only projection of the B01 staff-exit tee before a native join."""
import json

from w6_b01_walk_screen import physical, hold_shapes, get, polygon, footprint_checks, reserve_geometry


def screen():
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")["items"]
    grid,_,land = reserve_geometry()
    grid.update({key: r[2] for key,r in hold_shapes(traffic).items()})
    for row in plan:
        if row["layer"] in ("paths","roads","skate_routes","parking_access"):
            geom=physical(row)
            if geom is not None:
                grid[row["id"]]=geom
    del grid["W6-B01"]
    poly=polygon([(-328.16,-61.5),(-325.84,-61.5),(-325.84,-58.5),(-328.16,-58.5)])
    assert poly.IsValid() and land.Contains(poly)
    link = next(row for row in plan if row["id"]=="W6-P01")
    assert link["width"]==2 and link["points"][-1]==[-327,-60]
    near=footprint_checks(poly,[(k,g,g.GetEnvelope()) for k,g in grid.items() if k!="W6-P01"],9.)
    assert near and near[0][0]>.4
    return dict(scope="projected tee candidate only; no native ride or route opening",world_z_m=[-61.5,-58.5],
                available_clear_width_m=2.,candidate_hard_m=3.,previously_tested_m=[8.25,8.0],
                potential_held_continuous_m=19.25,candidate_formation_m2=poly.GetArea(),
                intended_w6_p01_reserve_overlap_m2=poly.Intersection(grid["W6-P01"]).GetArea(),
                guards_checked=len(grid),nearest_unrelated_reserves_m=near[:10],
                named_guards_m={k:poly.Distance(grid[k]) for k in ("J01","PC38","P01","N01","L-N01-02")})


if __name__=="__main__":
    print(json.dumps(screen(),indent=2))
