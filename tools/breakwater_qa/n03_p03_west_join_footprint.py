"""Exact generator cut difference; no demand to move other protected corridors."""
import argparse
import json
import math
from pathlib import Path
from e03_west_footprint import union
from j17_preflight import authored_at
from n08_gap_screen import curve_metrics, shift, station_grid
from next_road_spans import footprint_checks, get, point
from road_followup_audit import reserve_geometry

OLD=["NorthServiceN03S27775","N03CompactP03Approach"]
NEW="N03P03WestJoin"
def build(raw):
    assert not raw["old"]["rejected"] and not raw["new"]["rejected"],raw
    old=union(sum((raw["old"]["cuts"][k] for k in OLD),[]))
    joined=union(raw["new"]["cuts"][NEW])
    assert joined.IsValid() and joined.GetGeometryName()=="POLYGON"
    fresh=joined.Difference(old.Buffer(.0005,16))
    removed=old.Difference(joined.Buffer(.0005,16))
    assert fresh.GetArea()>0. and not fresh.IsEmpty()
    common, own, land=reserve_geometry()
    reserves=common|own["N03"]
    reserves.pop("N03")
    guards=[(k,g,g.GetEnvelope()) for k,g in reserves.items()]
    before=footprint_checks(old,guards,8.)
    after=footprint_checks(joined,guards,8.)
    nearest=footprint_checks(fresh,guards,8.)
    assert land.Contains(joined)
    assert nearest and nearest[0][0]>=.40,nearest
    assert after and after[0][0]>=.40,after
    survey=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    profile=next(r["stations_m_x_z_y"] for r in survey["road_profiles"] if r["id"]=="N03")
    grid=survey["grid"]
    def original_macro(xz):
        a,b=((xz[k]-grid[name])/grid["step"] for k,name in enumerate(("x_origin","z_origin")))
        i,j=math.floor(a),math.floor(b)
        x,z=a-i,b-j
        r=grid["rows_z_cols_x"]
        a,b,c,d=r[j][i],r[j][i+1],r[j+1][i],r[j+1][i+1]
        return a+(b-a)*x+(c-a)*z if x+z<=1. else d+(c-d)*(1.-x)+(b-d)*(1.-z)
    base=lambda s:authored_at(profile,s)[0]
    def taper(s):
        t=max(0.,min((s-280.)/14.,1.))
        return 1.5*t**3*(10.+t*(-15.+6.*t))
    result=curve_metrics(lambda s:shift(base,s,-taper(s)),base,station_grid(280.,294.,.075))
    assert result["min_local_radius_m"]>=20. and result["max_heading_deflection_deg"]<=12.,result
    restoration=json.loads(Path("examples/breakwater_r74/n03_p03_west_join/restoration_witnesses.json").read_text())
    restored=[]
    for row in restoration["witnesses"]:
        q=point(row["xz_m"])
        margin=q.Distance(removed.Boundary())
        assert old.Contains(q) and not joined.Contains(q) and removed.Contains(q) and margin>=.10, row
        reserved=footprint_checks(q,guards,4.)
        assert reserved and reserved[0][0]>.40, reserved
        near_station=min(station_grid(277.75,296.5,.025),key=lambda s:math.dist(base(s),row["xz_m"]))
        assert 284.5 < near_station < 289.25, (row,near_station)
        restored.append(dict(id=row["id"],inside_retired_area=True,nearest_nominal_chainage_m=round(near_station,3),
                             retired_area_boundary_margin_m=round(margin,6),
                             original_serialized_macro_y_m=round(original_macro(row["xz_m"]),8),
                             nearest_protected_id=reserved[0][1],nearest_protected_clearance_m=round(reserved[0][0],6)))
    def listed(rows):return [dict(id=i,clearance_m=round(d,6)) for d,i in rows[:7]]
    return dict(status="EXACT_CLOSED_IN_PLACE_JOIN_FOOTPRINT",new_hard_s_m=[286.75,289.5],unique_new_m=2.75,assembled_hard_s_m=[277.75,296.5],assembled_hard_m=18.75,
        old_formation_m2=round(old.GetArea(),6),new_entire_formation_m2=round(joined.GetArea(),6),
        added_footprint_m2=round(fresh.GetArea(),6),regraded_outside_old_boundary_reverted_m2=round(removed.GetArea(),6),
        reserves_tested=len(guards),profile_design=result,named_retired_interior_witnesses=restored,new_cut_nearest=listed(nearest),whole_formation_nearest=listed(after),baseline_nearest=listed(before),
        route_scope="two former interior caps only, no PC22 or PC25 opened; upper P03 span kept separate")

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native_log",type=Path)
    a=p.parse_args()
    row=next(s.removeprefix("N03_P03_WEST_JOIN_CUTS ") for s in a.native_log.read_text().splitlines() if s.startswith("N03_P03_WEST_JOIN_CUTS "))
    print(json.dumps(build(json.loads(row)),indent=2))
