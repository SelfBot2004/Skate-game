"""J24 true common-grade road throat: bounded and permanently held source probe."""
import argparse
import json
import math
from pathlib import Path
from e03_west_footprint import union
from next_road_spans import footprint_checks,geometry,get,line,point,polygon,rect
from j19_surface_export import ring, ring_sets, ears, area, insert, lattice_perimeter, macro_height
from j17_preflight import authored_at
from west_footway_footprints import reserves
from live_road_opportunities import vehicle_access_reserves

DIR=Path("examples/breakwater_r74/j24_pad")
SURFACE=DIR/"j24-surface.json"
REPORT=Path("docs/breakwater-docks/qa/j24-pad-plan.json")
Z0,Z1,XW,XE=262.40,270.75,-385.10,-370.0
STEP=.52

def guards():
    keep=reserves()
    gates=vehicle_access_reserves(get("R7_4_Integration_and_Stunt_Register.json"),
                                  get("R7_3_Whole_Map_Corrections.json"))
    for id,ribbon in gates.items():
        keep[id]=keep[id].Union(ribbon) if id in keep else ribbon
    for id in ("R401","R404","J24"):
        keep.pop(id)
    for p in sorted(Path("docs/breakwater-docks/qa").glob("*exact.json")):
        data=json.loads(p.read_text())
        for id,q in data.get("walk",{}).items():
            keep["ExactFootway:"+id]=union(q["cut"]+q["caps"])
        for key in ("exact_prior_road_cuts","exact_prior_road_caps"):
            if data.get(key):
                keep["ExactExisting:"+p.stem+":"+key]=union(data[key])
    return keep

def shifted_profile(profile,road,a,b):
    out=[]
    for i in range(round((b-a)*8)+1):
        s=a+i/8
        p,y=authored_at(profile,s)
        # Constant-slope horizontal offset avoids an artificial kink. Road
        # levels are confirmed against the independent local grade below.
        x,z=(p[0]-(.85+.089*(s-383)),p[1]) if road=="R401" else (p[0],p[1]+1.10)
        out.append([s,x,z,y])
    return out

def export():
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    master=get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    survey=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    j24=next(x for x in traffic["junctions"] if x["id"]=="J24")
    assert j24["point_xz"]==[-382,264] and j24["roads"]==["R401","R404"]
    prof={x["id"]:x["stations_m_x_z_y"] for x in survey["road_profiles"]}
    prof.update({x["id"]:x["stations_m_x_z_y"] for x in overlay["terrain_profile_overrides"]})
    spine=geometry(shifted_profile(prof["R401"],"R401",380,395),380.5,394,3.65,3.65,.125)
    branch=geometry(shifted_profile(prof["R404"],"R404",0,8),.25,7.5,3.5,3.5,.125)
    priority_union=spine.Union(branch)
    # The west lip is deliberately clipped before the crossing. This is
    # a grade/geometry experiment, not a full-width opening or ledger claim.
    envelope=rect((XW,Z0,XE,Z1))
    layers={"Carriageway":priority_union.Intersection(envelope)}
    for name,d in (("KerbToe",.029),("Kerb",.16),("ServiceShoulder",.34),("Feather",.83)):
        layers[name]=priority_union.Buffer(d,20).Intersection(envelope)
    formation=layers["Feather"]
    assert formation.GetGeometryName()=="POLYGON" and formation.IsValid()
    assert polygon(master["land_polygon"]).Contains(formation)
    keep=guards()
    entries=[(k,g,g.GetEnvelope()) for k,g in keep.items()]
    nearest=footprint_checks(formation,entries,5.)
    assert nearest and nearest[0][0]>=.40,nearest[:8]
    assert priority_union.Buffer(.83,20).Intersection(rect((XW,Z0,XE,271.50))).Intersects(keep["BatchFormation:R401J24North"])
    assert priority_union.Buffer(.83,20).Intersection(rect((-387.,Z0,XE,Z1))).Intersects(keep["PC52:1"])
    union=priority_union
    base=survey["grid"]
    outer=ring(formation)
    pins=lattice_perimeter(outer,base)
    asphalt_boundary=union.Boundary()
    def y(p):
        x,z=p
        grade=1.014-.00024*(z-266.)-.00035*(x+382.)
        dist=asphalt_boundary.Distance(point(p))
        if not union.Contains(point(p)):
            grade+=.120*min(1.,dist/.029)
            if dist>.34:
                u=min(1.,(dist-.34)/.49)
                grade=grade*(1.-u)+macro_height(base,p)*u
        fade=min(1.,max(0.,min(z-Z0,Z1-z,x-XW)/.75))
        fade=fade*fade*(3.-2.*fade)
        return round(macro_height(base,p)*(1.-fade)+grade*fade,8)
    regions={};old=None;area_stats={}
    for k,g in layers.items():
        section=g if old is None else g.Difference(old)
        area_stats[k]=round(section.GetArea(),6)
        faces=[]
        x0,x1,d0,d1=section.GetEnvelope()
        for ix in range(math.floor(x0/STEP),math.ceil(x1/STEP)):
            for iz in range(math.floor(d0/STEP),math.ceil(d1/STEP)):
                x,z=ix*STEP,iz*STEP
                cell=rect((x,z,x+STEP,z+STEP))
                for ring0 in ring_sets(section.Intersection(cell)):
                    for tri in ears(insert(ring0,pins)):
                        if area(list(tri))<1e-8:continue
                        faces.extend([[round(x,8),y((x,z)),round(z,8)] for x,z in tri])
        assert len(faces)>=3
        regions[k]=faces
        old=g
    specs=[]
    for id,z in [("South",Z0+.24),("North",Z1-.24)]:
        seg=formation.Intersection(line([(XW-.1,z),(XE,z)])).GetEnvelope()
        specs.append(dict(id=id,axis="x",fixed=z,lo=seg[0]-.045,hi=seg[1]+.045))
    west=XW+.20
    seg=formation.Intersection(line([(west,Z0-.1),(west,Z1+.1)])).GetEnvelope()
    specs.append(dict(id="Freight",axis="z",fixed=west,lo=seg[2]-.045,hi=seg[3]+.045))
    proof=dict(status="CLOSED_J24_GRADE_THROAT_PC46_PC52_HELD",road_ledger_add_m=0,
        scope="Limited R401/R404 shared grade; clipped west, not a full-width road or accessibility/turning acceptance",
        projected_formation_m2=round(formation.GetArea(),6),region_projected_m2=area_stats,
        cap_specs=specs,protected_geometry_count=len(keep),
        nearest_m={k:round(v,6) for v,k in nearest},hold_exclusions=["Own junction J24 only; no other protected buffer waived"],
        negative_controls=["Further north intersects existing R401J24North", "Further west intersects PC52"])
    return dict(formation_xz=insert(outer,pins),regions=regions,terminals=specs),proof

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    data,proof=export()
    for path,value in [(SURFACE,json.dumps(data,separators=(",",":"))+"\n"),(REPORT,json.dumps(proof,indent=2)+"\n")]:
        if a.verify and path.read_text()!=value:raise SystemExit(str(path)+" differs")
        if not a.verify:path.write_text(value)
    print(json.dumps(proof))
