"""Dedicated N08 closed west-offset approach; measures unchanged design guards."""
import argparse
import json
import math
from pathlib import Path
from next_road_spans import (ADVISORY, CLEAR, get, point, polygon, line, site,
                             registered_buffers, footprint_checks, rect)
from n08_gap_screen import authored_at, station_grid, shift, strip, curve_metrics

DESIGN=Path("examples/breakwater_r74/n08_west_shift/design.json")
OUTPUT=Path("docs/breakwater-docks/qa/n08-west-shift-screen.json")


def report(continuous=False):
    definition=DESIGN.with_name("continuous.json") if continuous else DESIGN
    d=json.loads(definition.read_text())
    row,=d["spans"]
    road=row["road"]
    assert road=="N08" and row["section"]=="left"
    assert d["state"]==("CLOSED_TWO_OUTER_CAPS_NO_JUNCTION_OPENING" if continuous else "CLOSED_NO_PORTAL_TIE")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    terrain=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    profile=next(r["stations_m_x_z_y"] for r in terrain["road_profiles"] if r["id"]==road)
    spec=next(r for r in traffic["roads"] if r["road"]==road)
    assert spec["width_m"]==7.
    assert d["west_shift_m"]==.74
    a,b=row["start_m"]-1.25,row["end_m"]+1.25
    assert not any(r["type"]=="hold" and r["from_m"]<b and r["to_m"]>a for r in spec["sections"])
    prior=[r["s_m"] for r in get("R74_Road_Staging_Public_Handoff.json")[road]]
    for path in sorted(Path("examples/breakwater_r74").glob("road_batch*/*.json")):
        prior += [[r["start_m"],r["end_m"]] for r in json.loads(path.read_text()).get("spans",[]) if r["road"]==road]
    displaced_length=0.
    if continuous:
        published=json.loads(Path("examples/breakwater_r74/road_batch/north_spans.json").read_text())["spans"]
        displaced=d["displaced_legacy_span"]
        remaining=json.loads(DESIGN.with_name("north_without_n08.json").read_text())["spans"]
        assert [x for x in published if x!=displaced]==remaining and published.count(displaced)==1
        assert displaced["road"]=="N08" and displaced["start_m"]==row["start_m"]
        prior.remove([displaced["start_m"],displaced["end_m"]])
        displaced_length=displaced["end_m"]-displaced["start_m"]
        assert d["taper_s_m"]==[104.,119.]
    assert all(y+1.25<=a or x-1.25>=b for x,y in prior)
    before=max(y+1.25 for x,y in prior if y+1.25<=a)
    old_rec=next(r for r in plan["items"] if r["id"]==d["lamp"]["id"])
    assert old_rec["point"]==d["lamp"]["old_xz"] and "move to furniture strip" in old_rec["description"]
    reserves={}
    for r in plan["items"]:
        if r["id"] not in (road,old_rec["id"]) and r["layer"] not in ADVISORY:
            q=site(r)
            if q is not None and not q.IsEmpty():reserves[r["id"]]=q if q.IsValid() else q.MakeValid()
    for r in traffic["junctions"]:
        reserves[r["id"]]=point(r["point_xz"]).Buffer(.75,16)
    for r in traffic["physical_crossing_candidates"]:
        for i,e in enumerate(r["ends"]):
            reserves[f'{r["id"]}:{i+1}']=line(e).Buffer(.5,16)
    reserves.update(registered_buffers(traffic).get(road,{}))
    for r in overlay["ground_stunt_assembly_register"]:
        reserves["R74:"+r["id"]]=polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"])>=2:reserves["approach:"+r["id"]]=line(r["access_link_xz"]).Buffer(.3,16)
    shapes=[(k,g,g.GetEnvelope()) for k,g in reserves.items()]
    base=lambda s:authored_at(profile,s)[0]
    def aligned(s):
        t=max(0.,min(1.,(s-104.)/15.))
        amount=d["west_shift_m"]*t*t*t*(10.+t*(-15.+6.*t)) if continuous else d["west_shift_m"]
        return shift(base,s,-amount)
    ss=station_grid(a,b,.075)
    formed=strip(aligned,ss,-6.11,4.33)
    old=strip(base,ss,-6.11,4.33)
    assert footprint_checks(old,shapes,CLEAR), "as-surveyed requires no shift"
    old_lamp=site(old_rec)
    lamp=point(d["lamp"]["local_xz"]).Buffer(d["lamp"]["radius_m"],32)
    assert formed.Intersects(old_lamp)
    assert formed.Distance(lamp)>=CLEAR and not footprint_checks(lamp,shapes,CLEAR)
    near=footprint_checks(formed,shapes,5.)
    assert near and near[0][0]>=CLEAR
    land=polygon(plan["land_polygon"])
    assert land.Contains(formed) and land.Contains(lamp)
    grid=terrain["grid"]
    ox,oz,st=grid["x_origin"],grid["z_origin"],grid["step"]
    cells=[]
    xlo,xhi,zlo,zhi=formed.GetEnvelope()
    for j in range(math.floor((zlo-oz)/st),math.floor((zhi-oz)/st)+1):
        for i in range(math.floor((xlo-ox)/st),math.floor((xhi-ox)/st)+1):
            if formed.Intersection(rect((ox+i*st,oz+j*st,ox+(i+1)*st,oz+(j+1)*st))).GetArea()<1e-7:continue
            assert all(grid["rows_z_cols_x"][zz][xx] is not None for zz in (j,j+1) for xx in (i,i+1))
            cells.append((i,j))
    metrics=curve_metrics(aligned,base,ss)
    hard_pts=[aligned(s) for s in station_grid(row["start_m"],row["end_m"],.025)]
    aligned_arc=sum(math.dist(p0,p1) for p0,p1 in zip(hard_pts,hard_pts[1:]))
    grade=max(abs((q[3]-p[3])/(q[0]-p[0])) for p,q in zip(profile,profile[1:]) if p[0]<b and q[0]>a)
    hard=row["end_m"]-row["start_m"]
    return dict(state=d["state"],road=road,hard_length_m=hard,new_hard_m=hard-displaced_length,
                previous_replacement_m=displaced_length,
                hard_span_m=[row["start_m"],row["end_m"]],formation_s_m=[a,b],
                aligned_arc_m=round(aligned_arc,6),
                width_m=7.,west_footway_m=1.8,east_maintenance_shoulder_m=.18,
                gap_to_prior_formation_m=a-before,untied_endpoints_m=[a,b],
                max_survey_grade_percent=round(grade*100,5),curve=metrics,
                intact_stock_raster_cells=len(cells), screened_shapes=len(shapes),
                minimum_clearance_m=round(near[0][0],6),
                nearest_m={k:round(v,6) for v,k in near},
                crossing_buffer_m=6.,junction_buffer_m=8.,
                unshifted_intersections=[k for v,k in footprint_checks(old,shapes,CLEAR)],
                lamp=dict(old_pos=d["lamp"]["old_xz"],new_pos=d["lamp"]["local_xz"],
                          old_overlap_m2=round(formed.Intersection(old_lamp).GetArea(),6),
                          new_road_clearance_m=round(formed.Distance(lamp),6),
                          new_other_clearances_m={k:round(v,6) for v,k in footprint_checks(lamp,shapes,3.)}))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    p.add_argument("--continuous",action="store_true")
    args=p.parse_args()
    text=json.dumps(report(args.continuous),indent=2)+"\n"
    target=OUTPUT.with_name("n08-continuous-screen.json") if args.continuous else OUTPUT
    if args.verify and target.read_text()!=text:raise SystemExit("N08 plan evidence changed")
    print(text,end="")
