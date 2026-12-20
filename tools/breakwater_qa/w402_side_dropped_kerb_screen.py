"""Exact GDAL existing-guard screen for a W402 side approach; no built/released route."""
import json
import math

from w402_lower_extension_screen import CLEAR, add, context, footprint_checks, get, polygon, scale


def screen():
    a, v, _, guards, land = context()
    old = guards.pop("W402LowerFootway")
    indexed = [(key, g, g.GetEnvelope()) for key, g in guards.items()]
    ortho = (-v[1], v[0])
    axis = lambda s, u: add(add(a, scale(s, v)), scale(u, ortho))
    grid = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]

    def height(xz):
        xz_f = [(q-grid[f"{axis}_origin"])/grid["step"] for axis,q in zip(("x","z"),xz)]
        i,j = map(math.floor, xz_f)
        x,z=(xz_f[0]-i,xz_f[1]-j)
        rows=grid["rows_z_cols_x"]
        p,q,b,d=rows[j][i],rows[j][i+1],rows[j+1][i],rows[j+1][i+1]
        return p+(q-p)*x+(b-p)*z if x+z<=1. else d+(b-d)*(1-x)+(q-d)*(1-z)

    def trial(s, side):
        stations=[(6.75,side*6.),(s+1.5,side*6.),(s+1.5,side*1.50025),
                  (s-1.5,side*1.50025),(s-1.5,side*3.),(6.75,side*3.)]
        shape=polygon([axis(*station) for station in stations])
        near=footprint_checks(shape,indexed,6.)
        overlap=shape.Intersection(old).GetArea()
        # Indicative height only. The new branch must positively prove the terrain join and old skin.
        roadway_heights=[height(axis(k,-4.5)) for k in (s-1.25,s,s+1.25)]
        deck_heights=[height(axis(k,0.))+.085+.012*1.25 for k in (s-1.25,s,s+1.25)]
        return dict(entry_centre_s_m=s,lateral_sign=side,station_offset_polygon=stations,
                    corridor_plan_m2=shape.GetArea(),land=bool(land.Contains(shape)),
                    nearest_guard_clearance_m={k:d for d,k in near[:8]},old_area_overlap_m2=overlap,
                    old_edge_gap_m=shape.Distance(old),
                    proposed_landing_to_existing_deck_rise_mm=[(y-x)*1000 for x,y in zip(roadway_heights,deck_heights)],
                    indicative_3_25m_average_grade_pct=100.*max(abs(y-x)/3.25 for x,y in zip(roadway_heights,deck_heights)),
                    passes_xy_plan=bool(land.Contains(shape) and near and near[0][0]>=CLEAR and overlap==0.))

    preferred=trial(12.25,-1)
    early=trial(11.75,-1)
    road_side=trial(12.25,1)
    assert preferred["passes_xy_plan"] and not (early["passes_xy_plan"] or road_side["passes_xy_plan"])
    return dict(scope="PLAN_ONLY_REQUIRES_DROPPED_KERB_AND_NATIVE_WELD",guards=len(guards),
                selected_east=preferred,early_old_cap_control=early,west_existing_road_control=road_side)

if __name__=="__main__":
    print(json.dumps(screen(),indent=2))
