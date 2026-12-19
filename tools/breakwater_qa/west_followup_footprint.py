"""Native west path follow-up footprint guard, including first-pass paths and J23/J25."""
import argparse
import json
from pathlib import Path
from e03_west_footprint import union
from next_road_spans import get, geometry, rect, footprint_checks, CLEAR
from west_footway_footprints import reserves, WINDOWS as BASE_WINDOWS

OUTPUT=Path("docs/breakwater-docks/qa/west-followup-clearance.json")
ROWS={
    "W403HeritageArm":("W403",16.25,34.25),
    "W402RepairNorthApproach":("W402",70.25,77.25),
    "W402MarineUpper":("W402",92.75,103.25),
    "W402MarineSouth":("W402",106.75,117.75),
}

def verify(source):
    walks=source["walk"]
    assert set(walks)==set(BASE_WINDOWS)|set(ROWS)
    previous=json.loads(OUTPUT.with_name("west-footway-native-footprints.json").read_text())["walk"]
    assert all(walks[k]==previous[k] for k in BASE_WINDOWS), "an original footway/cap footprint changed"
    holds=reserves()
    for k in ("exact_prior_road_cuts","exact_prior_road_caps"):
        assert source[k],k
        holds[k]=union(source[k])
    profiles={r["id"]:r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    # These held-world fixtures are intentionally independent, but screen
    # conservatively against them even without mounting their extra colliders.
    for id,main,branch,branch_h,limit in [
        ("J23",(232.,254.),(0.,10.),3.65,(-392.,115.,-373.20,128.25)),
        ("J25",(321.,359.),(0.,26.),3.,(-405.,204.,-367.,235.))]:
        route="R403" if id=="J23" else "R405"
        common=geometry(profiles["R401"],*main,3.65,3.65,.25)
        side=geometry(profiles[route],*branch,branch_h,branch_h,.25)
        holds[id+"PadAndCapReserve"]=common.Union(side).Buffer(.91,20).Intersection(rect(limit))
    values={}
    for id,(own,a,b) in ROWS.items():
        h=holds.copy()
        del h[own]
        for label,r in walks.items():
            assert r["cut"] and len(r["caps"])==2,label
            if label!=id:h["Walk:"+label]=union(r["cut"]+r["caps"])
        indexed=[(k,g,g.GetEnvelope()) for k,g in h.items()]
        span={}
        for feature in ("cut","caps"):
            g=union(walks[id][feature])
            assert g.IsValid() and not g.IsEmpty(),(id,feature)
            near=footprint_checks(g,indexed,5.)
            assert near and near[0][0]>=CLEAR,(id,feature,near[:8])
            span[feature]={"m2":round(g.GetArea(),6),"nearest_m":{k:round(d,6) for d,k in near[:7]}}
        values[id]=dict(route=own,hard_s_m=[a,b],walk_hard_m=b-a,clear_width_m=2.5,
                        guards=len(h),exact=span)
    return dict(status="CLOSED_WESTERN_FOOTWAY_FOLLOWUP",new_hard_m=sum(row["walk_hard_m"] for row in values.values()),
                existing_hard_m=sum(b-a for _,a,b in BASE_WINDOWS.values()),
                minimum_clearance_m=CLEAR,previous_footway_cut_and_cap_shapes_unchanged=True,spans=values)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("exact",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    result=json.dumps(verify(json.loads(a.exact.read_text())),indent=2)+"\n"
    if a.verify and result!=OUTPUT.read_text():raise SystemExit("West follow-up evidence differs")
    print(result,end="")
