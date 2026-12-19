"""K7-02 promenade exact native clearance including other staff and crossing holds."""
import argparse
import json
from pathlib import Path
from e03_west_footprint import union
from next_road_spans import get, polygon, footprint_checks, CLEAR
from west_footway_footprints import reserves, WINDOWS as BASE_WINDOWS

OUTPUT=Path("docs/breakwater-docks/qa/k702-walk-clearance.json")
ROWS={"K702BasinPromenade":("K7-02",164.,224.)}

def verify(source):
    walks=source["walk"]
    assert set(walks)==set(BASE_WINDOWS)|set(ROWS)
    previous=json.loads(OUTPUT.with_name("west-footway-native-footprints.json").read_text())["walk"]
    assert all(walks[k]==previous[k] for k in BASE_WINDOWS), "an original footway/cap footprint changed"
    holds=reserves()
    for k in ("exact_prior_road_cuts","exact_prior_road_caps"):
        # Candidate neighbourhood is x [-331,-232], z [314,350].
        # The full host has 86 checked road barriers, but its emitted
        # local cap array is deliberately empty when none occur here.
        assert isinstance(source[k],list),k
        if source[k]:holds[k]=union(source[k])
    staff=OUTPUT.with_name("w401-staff-exact.json")
    witness=json.loads(staff.read_text())["walk"]["W401ProtectedStaffApproach"]
    holds["W401NativeCutAndTwoCaps"]=union(witness["cut"]+witness["caps"])
    heritage=json.loads(OUTPUT.with_name("k704-walk-exact.json").read_text())["walk"]
    for id,h in heritage.items():
        if id.startswith("K704"):holds["K7-04Earlier:"+id]=union(h["cut"]+h["caps"])
    earlier=json.loads(OUTPUT.with_name("k701-walk-exact.json").read_text())["walk"]
    for id,h in earlier.items():
        if id.startswith("K701"):holds["K7-01Earlier:"+id]=union(h["cut"]+h["caps"])
    values={}
    shoreline=polygon(get("Breakwater_Docks_Masterplan_R7_1.json")["land_polygon"])
    assert shoreline.IsValid()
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
            assert shoreline.Contains(g) and g.Distance(shoreline.Boundary())>=5.,(id,feature,"shoreline")
            near=footprint_checks(g,indexed,50.)
            assert near and near[0][0]>=CLEAR,(id,feature,near[:8])
            span[feature]={"m2":round(g.GetArea(),6),"coastline_clearance_m":round(g.Distance(shoreline.Boundary()),6),"nearest_m":{k:round(d,6) for d,k in near[:7]}}
        values[id]=dict(route=own,hard_s_m=[a,b],walk_hard_m=b-a,clear_width_m=3.5,
                        guards=len(h),exact=span)
    return dict(status="CLOSED_K702_WEST_PROMENADE",new_hard_m=sum(row["walk_hard_m"] for row in values.values()),
                existing_hard_m=sum(b-a for _,a,b in BASE_WINDOWS.values()),
                minimum_clearance_m=CLEAR,emitted_local_prior_road_cuts=len(source["exact_prior_road_cuts"]),
                emitted_local_prior_road_caps=len(source["exact_prior_road_caps"]),
                previous_footway_cut_and_cap_shapes_unchanged=True,spans=values)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("exact",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    result=json.dumps(verify(json.loads(a.exact.read_text())),indent=2)+"\n"
    if a.verify and result!=OUTPUT.read_text():raise SystemExit("K7-02 exact promenade evidence differs")
    print(result,end="")
