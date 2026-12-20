"""Check the ACC-B14 closed middle reservation against the complete plan."""
import json
from pathlib import Path
from k324_walk_screen import physical,hold_shapes,footprint_checks,get,reserve_geometry,strip,cap,add,scale

def audit():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    row=next(r for r in plan["items"] if r["id"]=="ACC-B14")
    assert row["kind"]=="line" and row["width"]==2
    assert row["points"]==[[-187,229.5],[-156,229.5]]
    half=1.16
    heading=(1.,0.)
    x0,x1=.50,26.
    origin=add(row["points"][0],scale(x0,heading))
    end=add(row["points"][0],scale(x1,heading))
    deck=strip(origin,end,heading,half)
    cap_stations=[x0+.22,x1-.22]
    cap_centres=[add(row["points"][0],scale(s,heading)) for s in cap_stations]
    assert all(deck.Buffer(1e-8).Contains(cap(p,heading,half)) for p in cap_centres)
    source=Path("examples/breakwater_r74/acc_b14_walk/acc_b14_walk.gd")
    if source.is_file():
        text=source.read_text()
        assert all(line in text for line in ("const X_MIN := .50","const X_MAX := 26.",
            "const ORIGIN := Vector2(-186.5,229.5)","const HEADING := Vector2(1.,0.)",
            "const CAP_INSET := .22","Vector3(.12,1.14,2.32)","return 1.0"))
    common,_,land=reserve_geometry()
    common.update({k:r[2] for k,r in hold_shapes(traffic).items()})
    for item in plan["items"]:
        if item["layer"] in ("paths","roads","skate_routes","parking_access"):
            if (shape:=physical(item)) is not None:
                common[item["id"]]=shape
    del common[row["id"]]
    guards=[(k,g,g.GetEnvelope()) for k,g in common.items()]
    closest=footprint_checks(deck,guards,15.)
    assert land.Contains(deck) and deck.IsValid() and closest[0][0] >= .4
    return {"scope":"PLAN_ONLY_UNMOUNTED_NO_CREDIT","id":row["id"],"plan_chainage_m":[x0,x1],
        "length_m":x1-x0,"end_points_xz":[origin,end],"clear_width_m":2.,
        "footprint_m2":round(deck.GetArea(),8),"cap_size_m":[.12,1.14,2.32],
        "cap_stations_m":cap_stations,"cap_centres_xz":cap_centres,"protected_footprints":len(guards),
        "nearest_keepouts_m":{k:round(d,8) for d,k in closest[:10]},
        "key_keepouts_m":{k:round(deck.Distance(common[k]),8) for k in ["B14","PC49","W6-B14","N08"]}}

if __name__=="__main__":
    print(json.dumps(audit(),indent=2))
