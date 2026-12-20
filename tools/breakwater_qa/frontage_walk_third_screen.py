"""Verify closed frontage footprint against surveyed straight legs and held reservations."""
import json
import math
import re
from pathlib import Path
from osgeo import ogr
from k324_walk_screen import physical, hold_shapes, footprint_checks, get, reserve_geometry, strip, cap, add, scale

ROOT=Path("examples/breakwater_r74/frontage_walk_third")

def run():
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    source=(ROOT.parent/"frontage_walk_batch"/"frontage_walk.gd").read_text()
    assert all(x in source for x in ("Vector3(.12,1.14,2.32)", "CAP_INSET := .22", "return 1.0"))
    scene=(ROOT/"FrontageWalkThirdQA.tscn").read_text()
    by_id={i["id"]:i for i in plan["items"]}
    common,_,land=reserve_geometry()
    common.update({key:row[2] for key,row in hold_shapes(traffic).items()})
    for i in plan["items"]:
        if i["layer"] in ("paths","roads","skate_routes","parking_access"):
            if (g:=physical(i)) is not None:
                common[i["id"]]=g
    witnesses=json.loads(Path("examples/breakwater_r74/n05_shed_link/protected_witnesses.json").read_text())
    for key,points in witnesses.items():
        for idx,(x,z) in enumerate(points):
            g=ogr.Geometry(ogr.wkbPoint)
            g.AddPoint_2D(x,z)
            common[f"shed_witness/{key}/{idx}"]=g
    spans=[]
    previous_decks=[]
    for id_,lo,hi,origin,heading in re.findall(
        r'survey_id = "([^"]+)"\nstart_m = (\S+)\nend_m = (\S+)\norigin = Vector2\(([^)]+)\)\nheading = Vector2\(([^)]+)\)',scene):
        lo,hi=float(lo),float(hi)
        origin,heading=[tuple(map(float,x.split(","))) for x in (origin,heading)]
        row=by_id[id_]
        assert row["width"]==2
        station=0.
        for a,b in zip(row["points"],row["points"][1:]):
            length=math.dist(a,b)
            if station<lo<hi<station+length:
                true_heading=tuple((y-x)/length for x,y in zip(a,b))
                assert math.dist(true_heading,heading)<1e-10
                assert math.dist(origin,add(a,scale(lo-station,heading)))<1e-9
                break
            station+=length
        else:
            raise ValueError(f"{id_}: span not strictly within a straight surveyed leg")
        far=add(origin,scale(hi-lo,heading))
        deck=strip(origin,far,heading,1.16)
        caps=[cap(add(origin,scale(s-lo,heading)),heading,1.16) for s in (lo+.22,hi-.22)]
        assert all(deck.Buffer(1e-8).Contains(g) for g in caps)
        guards=[(k,g,g.GetEnvelope()) for k,g in common.items() if k!=id_]
        distances=footprint_checks(deck,guards,20)
        assert not footprint_checks(deck,guards,.4) and land.Contains(deck) and deck.IsValid()
        assert all(deck.Distance(g)>=.4 for g in previous_decks)
        previous_decks.append(deck)
        spans.append(dict(id=id_,plan_chainage_m=[lo,hi],length_m=hi-lo,clear_width_m=2.,
                          end_points_xz=[origin,far],footprint_m2=round(deck.GetArea(),8),
                          guard_count=len(guards),nearest_keepouts_m={k:round(d,8) for d,k in distances[:7]}))
    assert [s["id"] for s in spans]==["ACC-B13","ACC-B15","W6-P04"]
    return dict(scope="PLAN_SCREEN_ONLY_NO_ROUTE_OPENING",cap_size_m=[.12,1.14,2.32],spans=spans)

if __name__=="__main__":
    print(json.dumps(run(),indent=2))
