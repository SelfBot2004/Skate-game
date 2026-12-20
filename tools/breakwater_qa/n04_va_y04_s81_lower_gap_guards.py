"""Measure total and bounded lower-crack options against registered reserves."""
import json

from k324_walk_screen import reserve_geometry,physical,hold_shapes,get,footprint_checks
from n04_va_y04_mounted_cut_bound import polygon,xz
from n04_va_y04_s81_relocated_rim import QA


def run():
    source=json.loads((QA/"n04-va-y04-s81-lower-gap.json").read_text())
    band=polygon([xz(source[k]) for k in ("original_shared_a_xyz","t_vertex_xyz","original_shared_b_xyz")])
    common,_,land=reserve_geometry()
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    common.update({key:row[2] for key,row in hold_shapes(traffic).items()})
    for item in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if item["layer"] in ("paths","roads","skate_routes","parking_access"):
            if (g:=physical(item)) is not None:
                common[item["id"]]=g
    guards=[(k,g,g.GetEnvelope()) for k,g in common.items()]
    trials=[]
    for label,x in [("whole_band",None),("bounded_draft_rim",[-80.95,-80.625]),
                    ("wider_east_end",[-80.95,-80.600])]:
        shape=band if x is None else band.Intersection(polygon(
            [(x[0],219.95),(x[1],219.95),(x[1],220.75),(x[0],220.75)]))
        distances=footprint_checks(shape,guards,20)
        assert land.Contains(shape) and shape.IsValid()
        trials.append(dict(name=label,x_window=x,proposed_band_m2=shape.Area(),
                           remaining_band_m2=band.Difference(shape).Area(),
                           min_distance_m=distances[0][0],nearest=distances[0][1],
                           reaches_draft_rim=x is None or x[0]<-80.65<x[1],
                           pass_0_40_plan_only=distances[0][0]>=.40))
    assert [t["pass_0_40_plan_only"] for t in trials]==[False,True,False]
    return dict(scope="PLAN_SCREEN_ONLY_NOT_A_RESERVATION_RELEASE",credit_m=0,
                guard_count=len(guards),trials=trials)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
