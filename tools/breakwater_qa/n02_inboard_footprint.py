"""Read-only OGR gate for the actual compact Godot N02 cut and backing."""
import argparse
import hashlib
import json
from pathlib import Path

from osgeo import ogr
from e03_west_footprint import union
from live_road_opportunities import vehicle_access_reserves
from next_road_spans import CAP, CLEAR, footprint_checks, geometry, get, polygon
from road_additive_batch import mk_index
from road_followup_audit import reserve_geometry

def test(raw):
    model=json.loads(raw)
    source=model["literal_band_cuts"]
    cuts=[[[x,z] for x,_,z in face] for face in source]
    actual=union(cuts)
    assert source and actual.IsValid() and not actual.IsEmpty()
    common,widened,land=reserve_geometry()
    access=vehicle_access_reserves(get("R7_4_Integration_and_Stunt_Register.json"),get("R7_3_Whole_Map_Corrections.json"))
    guards=common|widened["N02"]
    for k,v in access.items():
        guards[k]=guards[k].Union(v) if k in guards else v
    del guards["N02"]
    p=mk_index()["N02"]["profile"]
    for id,a,b in (("NorthServiceN02S34750",347.5,355.25),("NorthServiceN02S37800",378.,384.25)):
        guards[id]=geometry(p,a-CAP,b+CAP,4.48,4.48,.025)
    distances=footprint_checks(actual,[(k,g,g.GetEnvelope()) for k,g in guards.items()],24.)
    counts={}
    material=[]
    def flatten(tri):
        return [[x,z] for x,_,z in tri]
    def signed(poly):
        a,b,c=poly
        return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    for name,faces in model["parts"].items():
        projected=[flatten(face) for face in faces]
        counts[name]=len(faces)
        if name=="InboardKerbBack":
            assert faces and all(signed(face)==0 for face in projected)
            continue
        assert all(signed(face)!=0 for face in projected),name
        material.extend(projected)
    def overlap(figures):
        p=[polygon(it) for it in figures]
        total=0.
        for i,a in enumerate(p):
            low=a.GetEnvelope()
            for b in p[i+1:]:
                high=b.GetEnvelope()
                if low[1]<=high[0] or high[1]<=low[0] or low[3]<=high[2] or high[3]<=low[2]:continue
                q=a.Intersection(b)
                if not q.IsEmpty() and q.GetDimension()==2:total+=q.GetArea()
        return total
    row_overlap=overlap(cuts)
    skin_overlap=overlap(material)
    packed=union(material)
    assert packed.IsValid()
    delta={"holes_m2":actual.Difference(packed).GetArea(),"outward_m2":packed.Difference(actual).GetArea()}
    cap_edge={tuple(f[i][::2]) for f in model["cuts"] for i in (0,3)}
    coarse=union([[[x,z] for x,_,z in f] for f in model["cuts"]])
    coarse_delta={"holes_m2":coarse.Difference(packed).GetArea(),"outward_m2":packed.Difference(coarse).GetArea()}
    back=model["parts"]["InboardKerbBack"]
    xz=set(tuple(v[::2]) for f in back for v in f)
    assert xz <= cap_edge
    data={"sha256":hashlib.sha256(raw).hexdigest(),"source_scope":model["source_surface"],"native_literal_band_cut_quads":len(cuts),"stock_coarse_cut_quads":len(model["cuts"]),"stock_coarse_packing_delta":coarse_delta,
        "parts_faces":counts,"cut_m2":actual.GetArea(),"packing_delta":delta,"literal_cut_pair_overlap_m2":row_overlap,"surface_face_pair_overlap_m2":skin_overlap,"positive_back_pins":len(xz),
        "all_back_pins_on_native_positive_cut_edge":True,"positive_back_footing_area":0.0,"guard_count":len(guards),"coast_m":actual.Distance(land.Boundary()),
        "nearest_m":dict((k,d) for d,k in distances[:8]),"unchanged_required_minimum_m":CLEAR,
        "land_contains":land.Contains(actual),"guard_pass":bool(distances and distances[0][0]>=CLEAR and actual.Distance(land.Boundary())>=.5),
        "seam_projected_exact":not (any(delta.values()) or row_overlap or skin_overlap)}
    return data

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("payload",type=Path)
    result=test(p.parse_args().payload.read_bytes())
    print(json.dumps(result,indent=2,sort_keys=True))
    raise SystemExit(int(not result["guard_pass"] or not result["seam_projected_exact"]))
