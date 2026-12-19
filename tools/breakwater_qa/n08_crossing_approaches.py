"""Check both exact N08 PC49/PC24 held approach ends without real crossings."""
import argparse
import json
import math
from pathlib import Path

from osgeo import ogr
from n08_gap_screen import authored_at, curve_metrics, shift, station_grid, strip
from next_road_spans import ADVISORY, get, line, point, polygon, registered_buffers, site

KIT = Path("examples/breakwater_r74/n08_west_shift")
MANIFEST = KIT / "crossing_approaches.json"
FLOOR = .40

def smoother(s,a,b):
    t=min(1.,max(0.,(s-a)/(b-a)))
    return t*t*t*(10.+t*(-15.+6.*t))

def reserves(road,traffic,plan,overlay):
    result={}
    for p in plan["items"]:
        if p["id"] in (road,"L-N08-05") or p["layer"] in ADVISORY: continue
        g=site(p)
        if g and not g.IsEmpty():
            result[p["id"]]=g if g.IsValid() else g.MakeValid()
    for x in traffic["junctions"]:
        result[x["id"]]=point(x["point_xz"]).Buffer(.75,16)
    for x in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(x["ends"],1):
            result[f"{x['id']}:{i}"]=line(ends).Buffer(.5,16)
    result.update(registered_buffers(traffic)[road])
    for x in overlay["ground_stunt_assembly_register"]:
        result["stunt:"+x["id"]]=polygon(x["envelope_polygon_xz"])
        if len(x["access_link_xz"])>=2:
            result["approach:"+x["id"]]=line(x["access_link_xz"]).Buffer(.3,16)
    inherited=json.loads((KIT/"continuous.json").read_text())["lamp"]
    result["L-N08-05-local-fixture-only"]=point(inherited["local_xz"]).Buffer(inherited["radius_m"],32)
    return result

def native_polygon(triangles):
    mp=ogr.Geometry(ogr.wkbMultiPolygon)
    for verts in triangles.values():
        if len(verts) % 3: raise ValueError("incomplete native triangles")
        for i in range(0,len(verts),3):
            xy=[(v[0],v[2]) for v in verts[i:i+3]]
            g=polygon(xy)
            if g.GetArea()>1e-10:mp.AddGeometry(g)
    combined=mp.UnionCascaded()
    if not combined or not combined.IsValid() or combined.IsEmpty():
        raise ValueError("invalid exact emitted physical footprint")
    return combined

def distances(g,features):
    ep=g.GetEnvelope()
    near={}
    for id,v in features.items():
        a,b,c,d=v.GetEnvelope()
        if a>ep[1]+5. or b<ep[0]-5. or c>ep[3]+5. or d<ep[2]-5.: continue
        near[id]=g.Distance(v)
    ordered=sorted(near.items(),key=lambda x:(x[1],x[0]))
    return {k:round(v,6) for k,v in ordered[:24]}

def analyze(file=None):
    sample=json.loads(MANIFEST.read_text())
    span,=sample["spans"]
    road=span["road"]
    start,end=span["start_m"],span["end_m"]
    a,b=start-1.25,end+1.25
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    profile=next(x["stations_m_x_z_y"] for x in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if x["id"]==road)
    advertised=next(x for x in traffic["roads"] if x["road"]==road)
    assert advertised["width_m"]==7
    assert not any(x["type"]=="hold" and x["from_m"]<b and x["to_m"]>a for x in advertised["sections"])
    stops={x["id"]:x for x in traffic["physical_crossing_candidates"] if x["road"]==road}
    assert stops.keys()=={"PC49","PC24"}
    previous=json.loads((KIT/"continuous.json").read_text())["spans"][0]
    assert [previous["start_m"],previous["end_m"]]==sample["baseline_hard_m"]
    feats=reserves(road,traffic,plan,overlay)
    base=lambda s:authored_at(profile,s)[0]
    def fitted(s):
        w = -.215*(1.-smoother(s,92.5,101.5)) + .74*smoother(s,104.,119.) + .15*smoother(s,145.,152.)
        return shift(base,s,-w)
    stations=station_grid(a,b,.075)
    footprint=strip(fitted,stations,-6.11,4.33)
    before=distances(footprint,feats)
    assert min(before.values())>FLOOR,"Planned continuation violates a retained reservation"
    refs={x:round(footprint.Distance(feats[x+":1"]),6) for x in ("PC49","PC24")}
    absent_bridge=strip(base,station_grid(72.25,start,.075),-3.5,3.5)
    bridge_overlap=absent_bridge.Intersection(feats["PC49:1"]).GetArea()
    assert bridge_overlap>0. and absent_bridge.Intersection(feats["W6-B14"]).GetArea()>0.

    info={"scope":"Closed road approach preview only. Existing N08 fixture choices are not additive; no crossing or playable opening.",
          "hard_s_m":[start,end],"old_hard_s_m":sample["baseline_hard_m"],"additional_hard_m":(previous["start_m"]-start)+(end-previous["end_m"]),
          "formation_s_m":[a,b],"nominal_carriageway_m":7.,"formation_plan_m2":round(footprint.GetArea(),6),
          "curve":curve_metrics(fitted,base,stations),"registered_crossing_bounds_m":refs,"planned_nearest_m":before,
          "registered_protected_shapes":len(feats),
          "middle_gap_not_built":{"s_m":[72.25,start],"hard_length_m":start-72.25,
              "as_surveyed_7m_bridge_overlap_pc49_m2":round(bridge_overlap,6),
              "as_surveyed_7m_bridge_overlap_w6_b14_m2":round(absent_bridge.Intersection(feats["W6-B14"]).GetArea(),6)}}
    if file:
        engine=json.loads(file.read_text())
        actual=native_polygon(engine["regions"])
        native=distances(actual,feats)
        native_refs={x:round(actual.Distance(feats[x+":1"]),6) for x in ("PC49","PC24")}
        assert min(native.values())>=FLOOR,"Native-only formation violates a retained reservation"
        guards={}
        assert len(engine["outer_holds"])==2
        for id, coords in engine["outer_holds"].items():
            g=polygon(coords)
            guards[id]=distances(g,feats)
            assert min(guards[id].values())>=FLOOR, f"Guard {id} violates a retained reservation"
        info.update(native_formation_m2=round(actual.GetArea(),6),native_nearest_m=native, native_padded_crossing_distance_m=native_refs, exact_native_guard_clearances_m=guards)
    return info

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native",type=Path)
    args=parser.parse_args()
    print(json.dumps(analyze(args.native),indent=2))
