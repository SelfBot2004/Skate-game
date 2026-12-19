"""Exact single-owner J23 merge-pad geometry. No crossing release."""
import argparse
import json
import math
from pathlib import Path
from next_road_spans import (ADVISORY,footprint_checks,geometry,get,line,point,polygon,rect,
                             registered_buffers,site)
from j19_surface_export import ring, ring_sets, ears, area, insert, lattice_perimeter, macro_height
from j17_preflight import authored_at

DIR=Path("examples/breakwater_r74/j23_pad")
SURFACE=DIR/"j23-surface.json"
REPORT=Path("docs/breakwater-docks/qa/j23-pad-plan.json")
Z0,Z1=115.,128.25
XE=-373.20
STEP=.52

def export():
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    master=get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    survey=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    loc={x["id"]:x for x in traffic["junctions"]}["J23"]
    assert loc["point_xz"]==[-381,124] and loc["roads"]==["R401","R403"]
    prof={x["id"]:x["stations_m_x_z_y"] for x in survey["road_profiles"]}
    prof.update({x["id"]:x["stations_m_x_z_y"] for x in overlay["terrain_profile_overrides"]})
    guard={}
    for item in master["items"]:
        if item["id"] in ("R401","R403") or item["layer"] in ADVISORY:continue
        g=site(item)
        if g is not None and not g.IsEmpty():guard[item["id"]]=g if g.IsValid() else g.MakeValid()
    for road in ["R401","R403"]:
        for k,v in registered_buffers(traffic).get(road,{}).items():
            if k!="J23":guard[k]=v
    for item in overlay["ground_stunt_assembly_register"]:
        guard["R74:"+item["id"]]=polygon(item["envelope_polygon_xz"])
        if len(item["access_link_xz"])>1:guard["access:"+item["id"]]=line(item["access_link_xz"]).Buffer(.30,16)
    prior=get("R74_Road_Staging_Public_Handoff.json")
    # Guard exact public formations and every overlapping batch manifest road.
    for id,w in [("R401",3.65),("R403",3.65)]:
        for span in prior.get(id,[]):
            a,b=span["s_m"];safe=geometry(prof[id],a-1.25,b+1.25,w+2.61,w+2.61,.10)
            if safe is not None:guard["Public:"+id+":"+str(a)]=safe
    for source in sorted(Path("examples/breakwater_r74").glob("road_batch*/*.json")):
        for s in json.loads(source.read_text()).get("spans",[]):
            id=s["road"]
            if id not in ("R401","R403"):continue
            w=3.65 if id=="R401" else 3.65
            plus=2.61 if s["section"] in ("left","dual") else .83
            minus=2.61 if s["section"] in ("right","dual") else .83
            guard["Batch:"+s["id"]]=geometry(prof[id],s["start_m"]-1.25,s["end_m"]+1.25,w+plus,w+minus,.1)
    envelope=rect((-392,Z0,XE,Z1))
    hard0=geometry(prof["R401"],232.,254.,3.65,3.65,.25)
    hard1=geometry(prof["R403"],0.,10.,3.65,3.65,.25)
    union=hard0.Union(hard1)
    hard=union.Intersection(envelope)
    assert hard.GetGeometryName()=="POLYGON"
    # Only longitudinal surveyed strips and a shared acute merge. No turning
    # corridor through the PC45 boundary. Rounded outer landscape termination.
    layers={"Carriageway":hard}
    for name,v in [("KerbToe",.029),("Kerb",.16),("ServiceShoulder",.34),("Feather",.83)]:
        layers[name]=union.Buffer(v,20).Intersection(envelope)
    formation=layers["Feather"]
    assert formation.IsValid()
    nearest=footprint_checks(formation,[(k,g,g.GetEnvelope()) for k,g in guard.items() if g is not None],5.)
    assert nearest and nearest[0][0]>=.40,nearest[:6]
    assert polygon(master["land_polygon"]).Contains(formation)
    assert union.Buffer(.83,20).Intersection(rect((-392,Z0,XE,130.))).Intersects(guard["W402"]), "long north variant must fail W402"
    base=survey["grid"]
    outer=ring(formation)
    pins=lattice_perimeter(outer,base)
    asphalt_boundary=union.Boundary()
    def y(p):
        x,z=p
        grade=.979+.00022*(z-124.)-.00062*(x+381.)
        dist=asphalt_boundary.Distance(point(p))
        if not union.Contains(point(p)):
            grade+=.120*min(1.,dist/.029)
            if dist>.34:
                u=min(1.,(dist-.34)/.49)
                grade=grade*(1.-u)+macro_height(base,p)*u
        fade=min(1.,max(0.,min(z-Z0,Z1-z,XE-x)/1.15))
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
    cap_specs=[]
    x_corner,z_corner=-373.68,127.91
    south_z=Z0+1.30
    south=formation.Intersection(line([(-392,south_z),(-370,south_z)])).GetEnvelope()
    north=formation.Intersection(line([(-392,z_corner),(-370,z_corner)])).GetEnvelope()
    east=formation.Intersection(line([(x_corner,114.),(x_corner,130.)])).GetEnvelope()
    # Two straight screens meet at a sealed corner because a standalone
    # three-portal nose would intrude into the protected repair footway.
    cap_specs.append(dict(id="SpineApproach",axis="x",fixed=south_z,lo=south[0]-.048,hi=south[1]+.048))
    cap_specs.append(dict(id="SpineFootwayHold",axis="x",fixed=z_corner,lo=north[0]-.048,hi=x_corner-.09))
    cap_specs.append(dict(id="BranchApproach",axis="z",fixed=x_corner,lo=east[2]-.048,hi=z_corner+.09))
    def s_at(id,coordinate):
        lo,hi=(232.,254.) if id=="R401" else (0.,10.)
        axis=1 if id=="R401" else 0
        for _ in range(40):
            m=(lo+hi)*.5
            if authored_at(prof[id],m)[0][axis]<coordinate:lo=m
            else:hi=m
        return round((lo+hi)*.5,6)
    paths={"R401":[s_at("R401",Z0+1.15),s_at("R401",Z1-1.15)],"R403":[0.,s_at("R403",XE-1.15)]}
    proof=dict(state="HELD_SHARED_GRADE_PAD_NO_SWEEP_RELEASE",projected_formation_m2=round(formation.GetArea(),6),
       region_projected_m2=area_stats,areas_in_world_z=[Z0,Z1],hard_s_m=paths,
       double_count_note="Route chainages share one central surface; area is union, not additive asphalt",
       plan_clearance_m={k:round(v,6) for v,k in nearest},priority_route="R401",branch_route="R403",
       terminals=cap_specs,existing_pc42_buffer_m=6.,
       negative_control="Continuing north to z130 enters unchanged W402 footway")
    return dict(formation_xz=insert(outer,pins),regions=regions,terminals=cap_specs),proof

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    data,proof=export()
    for path,value in [(SURFACE,json.dumps(data,separators=(",",":"))+"\n"),(REPORT,json.dumps(proof,indent=2)+"\n")]:
        if a.verify and path.read_text()!=value:raise SystemExit(str(path)+" differs")
        if not a.verify:path.write_text(value)
    print(json.dumps(proof))
