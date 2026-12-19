"""Conservative planning footprint + exact emitted native formation and guard polygons."""
import argparse
import json
import math
from pathlib import Path

from e03_west_footprint import union
from j17_preflight import authored_at
from next_road_spans import footprint_checks, get, polygon
from road_followup_audit import reserve_geometry

MANIFEST=Path("examples/breakwater_r74/district_extra_roads/spans.json")
TARGET=Path("docs/breakwater-docks/qa/district-extra-roads-plan.json")


def artifact(path,prefix):
    if path is None:
        return None
    text=next(s for s in path.read_text().splitlines() if s.startswith(prefix))
    return json.loads(text[len(prefix):])


def main(cuts=None,caps=None):
    common, reserved, land=reserve_geometry()
    profiles={r["id"]:r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    dims={"N04":7.,"N05":5.5}
    pieces=[]
    saved=[]
    for row in json.loads(MANIFEST.read_text())["spans"]:
        key=row["id"]
        road=row["road"]
        protect=common|reserved.get(road,{})
        protect.pop(road,None)
        guard=[(k,g,g.GetEnvelope()) for k,g in protect.items()]
        pr=profiles[road]
        a,b=row["start_m"],row["end_m"]
        shift=row["offset_m"]
        half=dims[road]/2.
        def edge(s,u):
            return authored_at(pr,s)[0] if not u else moved(lambda q:authored_at(pr,q)[0],s,u)
        def moved(center,s,u):
            x,z=center(s)
            x1,z1=center(s-.12)
            x2,z2=center(s+.12)
            dx,dz=x2-x1,z2-z1
            h=math.hypot(dx,dz)
            return x-u*dz/h,z+u*dx/h
        def center(s):
            return edge(s,shift)
        lo,hi=a-1.25,b+1.25
        n=math.ceil((hi-lo)/.035)
        stations=[lo+(hi-lo)*i/n for i in range(n+1)]
        width_l=half+row["positive_edge_m"]+.05
        width_r=half+row["negative_edge_m"]+.05
        g=polygon([moved(center,q,width_l) for q in stations]+[moved(center,q,-width_r) for q in reversed(stations)])
        def proof(shape):
            assert shape.IsValid() and land.Contains(shape), key
            near=footprint_checks(shape,guard,10.)
            assert near and near[0][0]>=.40, (key, near)
            return {"area_m2":round(shape.GetArea(),6),"nearest_m":{k:round(dist,6) for dist,k in near[:8]}}
        exact=None if cuts is None else union(cuts["cuts"][key])
        if exact is not None:
            assert exact.GetGeometryName()=="POLYGON"
        panel=None if caps is None else [proof(polygon(r)) for r in caps["footprints"][key]]
        r={"id":key,"road":road,"hard_s_m":[a,b],"formation_s_m":[lo,hi],"hard_m":b-a,"asphalt_width_m":2.*half,
           "asymmetric_kerb_apron_feather": [row["positive_edge_m"],row["negative_edge_m"]],
           "local_profile_offset_m":shift,"conservative_cap_inclusive_plan":proof(g),
           "exact_native_cuts":None if exact is None else proof(exact),"exact_native_caps":panel}
        shape=g if exact is None else exact
        for prior in saved: assert shape.Distance(prior)>=.4
        saved.append(shape)
        pieces.append(r)
    if cuts is not None:
        assert not cuts["rejected"]
    return {"status":"EXACT_CLOSED_FORMATION_AND_CAPS" if caps else ("EXACT_FORMATION_PLAN_SCREEN" if cuts else "CONSERVATIVE_PLAN_SCREEN"),
            "new_hard_m":sum(p["hard_m"] for p in pieces),"spans":pieces,"roads_opened":0,
            "scope":"Independent capped pavement; neither joins nor walkways added, all old closures intact."}
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--cuts",type=Path)
    p.add_argument("--caps",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    r=json.dumps(main(artifact(a.cuts,'DISTRICT_EXTRA_CUTS '),artifact(a.caps,'DISTRICT_EXTRA_CAPS ')),indent=2)+"\n"
    if a.verify and r!=TARGET.read_text():
        raise SystemExit("District extra road report differs")
    print(r,end="")
