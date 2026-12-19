"""Exact single-owner J25 merge-pad geometry. No crossing release."""
import argparse
import json
import math
from pathlib import Path
from next_road_spans import (ADVISORY,footprint_checks,geometry,get,line,point,polygon,rect,
                             registered_buffers,site)
from j19_surface_export import ring, ring_sets, ears, area, insert, lattice_perimeter, macro_height
from j17_preflight import authored_at

DIR=Path("examples/breakwater_r74/j25_pad")
SURFACE=DIR/"j25-surface.json"
REPORT=Path("docs/breakwater-docks/qa/j25-pad-plan.json")
Z0,Z1=204.,235.
STEP=.52

def export(join_spur=False):
    trim_branch_z=235. if join_spur else Z1
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    master=get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    survey=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    loc={x["id"]:x for x in traffic["junctions"]}["J25"]
    assert loc["point_xz"]==[-382,215] and loc["roads"]==["R401","R405"]
    prof={x["id"]:x["stations_m_x_z_y"] for x in survey["road_profiles"]}
    prof.update({x["id"]:x["stations_m_x_z_y"] for x in overlay["terrain_profile_overrides"]})
    guard={}
    for item in master["items"]:
        if item["id"] in ("R401","R405") or item["layer"] in ADVISORY:continue
        g=site(item)
        if g is not None and not g.IsEmpty():guard[item["id"]]=g if g.IsValid() else g.MakeValid()
    for road in ["R401","R405"]:
        for k,v in registered_buffers(traffic).get(road,{}).items():
            if k!="J25":guard[k]=v
    for item in overlay["ground_stunt_assembly_register"]:
        guard["R74:"+item["id"]]=polygon(item["envelope_polygon_xz"])
        if len(item["access_link_xz"])>1:guard["access:"+item["id"]]=line(item["access_link_xz"]).Buffer(.30,16)
    prior=get("R74_Road_Staging_Public_Handoff.json")
    # Guard exact public formations and every overlapping batch manifest road.
    for id,w in [("R401",3.65),("R405",3.)]:
        for span in prior.get(id,[]):
            a,b=span["s_m"];safe=geometry(prof[id],a-1.25,b+1.25,w+2.61,w+2.61,.10)
            if safe is not None:guard["Public:"+id+":"+str(a)]=safe
    for source in sorted(Path("examples/breakwater_r74").glob("road_batch*/*.json")):
        for s in json.loads(source.read_text()).get("spans",[]):
            id=s["road"]
            if join_spur and s["id"]=="ReserveR401Spur":continue
            if id not in ("R401","R405"):continue
            w=3.65 if id=="R401" else 3.
            plus=2.61 if s["section"] in ("left","dual") else .83
            minus=2.61 if s["section"] in ("right","dual") else .83
            guard["Batch:"+s["id"]]=geometry(prof[id],s["start_m"]-1.25,s["end_m"]+1.25,w+plus,w+minus,.1)
    envelope=rect((-405,Z0,-367,Z1))
    hard0=geometry(prof["R401"],321.,368.25 if join_spur else 359.,3.65,3.65,.25)
    hard1=geometry(prof["R405"],0.,26.,3.,3.,.25)
    branch_envelope=rect((-405,Z0,-367,trim_branch_z))
    union=hard0.Union(hard1.Intersection(branch_envelope)) if join_spur else hard0.Union(hard1)
    hard=union.Intersection(envelope)
    assert hard.GetGeometryName()=="POLYGON"
    # Only longitudinal surveyed strips and a shared acute merge. No turning
    # corridor through the PC45 boundary. Rounded outer landscape termination.
    layers={"Carriageway":hard}
    for name,v in [("KerbToe",.029),("Kerb",.16),("ServiceShoulder",.34),("Feather",.83)]:
        layers[name]=(hard0.Buffer(v,20).Union(hard1.Buffer(v,20).Intersection(branch_envelope)) if join_spur else union.Buffer(v,20)).Intersection(envelope)
    formation=layers["Feather"]
    assert formation.IsValid()
    nearest=footprint_checks(formation,[(k,g,g.GetEnvelope()) for k,g in guard.items() if g is not None],5.)
    assert nearest and nearest[0][0]>=.40,nearest[:6]
    assert polygon(master["land_polygon"]).Contains(formation)
    assert hard1.Intersection(guard["PC45:1"]).GetArea()>0., "full upper extension must fail PC45"
    base=survey["grid"]
    outer=ring(formation)
    pins=lattice_perimeter(outer,base)
    asphalt_boundary=union.Boundary()
    def y(p):
        x,z=p
        grade=1.003+.00041*(z-215.)
        dist=asphalt_boundary.Distance(point(p))
        if join_spur and z>=235.:
            # Blend the older pad plane to the surveyed reserve-spur crown.
            to_spur=max(0.,min(1.,(z-235.)/5.))
            to_spur=to_spur*to_spur*(3.-2.*to_spur)
            s_hint=360.+(z-240.831)
            center,height=authored_at(prof["R401"],s_hint)
            u=min(3.65,abs(x-center[0]))
            grade=grade*(1.-to_spur)+(height-.018*u)*to_spur
        if join_spur and x < -386.49:
            # Keep the R405 end and side support on its old taper to macro.
            branch_fade=max(0.,min(1.,(trim_branch_z-z)/1.25))
            branch_fade=branch_fade*branch_fade*(3.-2.*branch_fade)
            # This fade is applied to completed material heights below.
        if not union.Contains(point(p)):
            grade+=.120*min(1.,dist/.029)
            if dist>.34:
                u=min(1.,(dist-.34)/.49)
                grade=grade*(1.-u)+macro_height(base,p)*u
        fade=min(1.,max(0.,min(z-Z0,Z1-z)/1.25))
        fade=fade*fade*(3.-2.*fade)
        if join_spur and x<-386.49 and z>trim_branch_z-1.25:
            across=max(0.,min(1.,(-386.49-x)/.70))
            fade*=1.-across*(1.-branch_fade)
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
    term_specs=[("Inbound122",Z0+1.39),("PairedThroat",trim_branch_z-1.39)]
    if join_spur:term_specs.append(("SpurNorth",Z1-1.39))
    for label,z in term_specs:
        g=formation.Intersection(line([(-410,z),(-360,z)]))
        assert g.GetGeometryName()=="LINESTRING",(label,g.ExportToWkt())
        x0,x1,_,_=g.GetEnvelope()
        cap_specs.append(dict(id=label,z=z,left_x=x0-.048,right_x=x1+.048))
    # Survey-indexed lengths exclude the 1.25m longitudinal transition at each end.
    def s_at(id,z):
        lo,hi=(315.,368.25 if join_spur else 360.) if id=="R401" else (0.,26.)
        for _ in range(40):
            m=(lo+hi)*.5
            if authored_at(prof[id],m)[0][1]<z:lo=m
            else:hi=m
        return round((lo+hi)*.5,6)
    paths={"R401":[s_at("R401",Z0+1.25),s_at("R401",Z1-1.25)],"R405":[0.,s_at("R405",trim_branch_z-1.25)]}
    proof=dict(state="HELD_SHARED_GRADE_PAD_NO_SWEEP_RELEASE",projected_formation_m2=round(formation.GetArea(),6),
       region_projected_m2=area_stats,areas_in_world_z=[Z0,Z1],hard_s_m=paths,
       double_count_note="Route chainages share one central surface; area is union, not additive asphalt",
       plan_clearance_m={k:round(v,6) for v,k in nearest},priority_route="R401",branch_route="R405",
       terminals=cap_specs,existing_pc44_pc45_buffers_m=6.,
       negative_control="Continuing R405 to s26 enters PC45 buffer")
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
