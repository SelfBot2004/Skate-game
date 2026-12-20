"""Screen independent W6-B03 straight leaves in plan; no native acceptance."""
import json
import math
from pathlib import Path
from k324_walk_screen import physical, hold_shapes, footprint_checks, get
from k324_walk_screen import reserve_geometry, cap, strip, xy
from osgeo import ogr

PATH = "W6-B03"
CLEARANCE = .4

def run():
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    own = next(row for row in plan["items"] if row["id"] == PATH)
    common, _, land = reserve_geometry()
    common.update({k:r[2] for k,r in hold_shapes(traffic).items()})
    for row in plan["items"]:
        if row["layer"] in ("paths","roads","skate_routes","parking_access"):
            if (shape:=physical(row)) is not None:
                common[row["id"]]=shape
    del common[PATH]
    witnesses = json.loads(Path("examples/breakwater_r74/n05_shed_link/protected_witnesses.json").read_text())
    for key, points in witnesses.items():
        for i, (x,z) in enumerate(points):
            g=ogr.Geometry(ogr.wkbPoint)
            g.AddPoint_2D(x,z)
            common[f"shed_witness/{key}/{i}"]=g
    guards = [(k,g,g.GetEnvelope()) for k,g in common.items()]
    assert own["width"]==2 and "N05" in common and "ACC-B04" in common
    candidates=[]
    for x,z,length in [(-195,-38,58),(-135,-40,6),(-127,-42,4)]:
        for i,p in enumerate(own["points"]):
            if p==[x,z]:
                assert own["points"][i:i+int(length/2)+1]==[[x+j,z] for j in range(0,int(length)+1,2)]
                previous=sum(math.dist(a,b) for a,b in zip(own["points"][:i],own["points"][1:i+1]))
                break
        else:
            raise ValueError("Straight survey leg no longer matches")
        spans=[]
        for ticks in range(1,int(length*4)-1):
            a=x+ticks*.25
            b=a+.25
            g=strip((a,z),(b,z),(1.,0.),1.16)
            hits=footprint_checks(g,guards,CLEARANCE)
            if hits or not land.Contains(g):
                continue
            if spans and spans[-1][1]==a:
                spans[-1][1]=b
            else:
                spans.append([a,b])
        for a,b in spans:
            if b-a<2:
                continue
            deck=strip((a,z),(b,z),(1.,0.),1.16)
            assert land.Contains(deck) and not footprint_checks(deck, guards,CLEARANCE)
            centres=[a+.22,b-.22]
            caps=[cap((cx,z),(1.,0.),1.16) for cx in centres]
            assert all(deck.Buffer(1e-8).Contains(c) for c in caps)
            candidates.append({"endpoints_xz":[[a,z],[b,z]],"plan_chainage_m":[previous+a-x,previous+b-x],
             "length_m":b-a,"footprint_m2":round(deck.GetArea(),6),"cap_centres_xz":[[cx,z] for cx in centres],
             "nearest":[[k,round(d,6)] for d,k in footprint_checks(deck,guards,20)[:5]],
             "acc_b04_clearance_m":round(deck.Distance(common["ACC-B04"]),6),
             "n05_plan_clearance_m":round(deck.Distance(common["N05"]),6)})
    source = Path("examples/breakwater_r74/w6_b03_walk/w6_b03_walk.gd").read_text()
    assert [(r["length_m"], r["endpoints_xz"]) for r in candidates] == [
        (16.5, [[-193.5, -38], [-177.0, -38]]), (6., [[-143.75, -38], [-137.75, -38]])]
    assert all(t in source for t in ("-143.75 if east else -193.5,-38.",
        "EAST_START+6.", "WEST_START+16.5", "Vector3(.12,1.14,2.32)", "CAP_INSET := .22"))
    assert all(str(r["plan_chainage_m"][0]) in source for r in candidates)
    return {"scope":"UNMOUNTED_PLAN_ONLY_NO_CREDIT","path":PATH,"clear_width_m":2.,"kerb_each_m":.16,
            "cap_size_m":[.12,1.14,2.32],"screened_objects":len(guards),"candidates":candidates}

if __name__=="__main__":
    print(json.dumps(run(),indent=2))
