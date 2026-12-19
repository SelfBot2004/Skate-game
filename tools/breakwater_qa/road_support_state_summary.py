"""Reduce a read-only stock rider support-state report into checkable statistics."""
import argparse
import hashlib
import json
import statistics
from pathlib import Path

MARKER = "ROAD_SUPPORT_STATE "

def stats(xs):
    return {"min": round(min(xs), 7), "median": round(statistics.median(xs), 7), "max": round(max(xs), 7)} if xs else None

def expectation(case):
    name = case["name"]
    return "J19PadCarriageway" if name.startswith("J19") else name.split()[0]+"Carriageway"

def summary(data):
    cases=[]
    for case in data["checks"]:
        expected=expectation(case)
        out=case["stock"]
        events=case["observed"]
        flags=[r for r in events if r["classification"] in ("floor_loss","already_air")]
        controls=[r for r in events if r["classification"]=="periodic_control"]
        by_tick={r["tick"]:r for r in events}
        plain=[r for r in flags if not r["slide_collisions"]]
        cases.append({"name":case["name"], "strict_driver_pass":out.get("pass",False),
            "reported_floor_flags":out.get("floor_losses",0), "bracket_flags":len(flags),
            "relative_ticks_match": not isinstance(out.get("loss_trace"),list) or
                                     [r["tick"] for r in flags]==[r["tick"] for r in out["loss_trace"]],
            "expected_road_owner":expected, "guard_tick":out.get("guard_tick",-1),
            "flag_ticks":[r["tick"] for r in flags],
            "flag_with_wall":sum(r["post"]["wall"] for r in flags),
            "flag_at_guard_first_contact":sum(r["tick"]==out.get("guard_tick",-1) for r in flags),
            "flag_recovered_next_tick":sum(by_tick.get(r["tick"]+1,{}).get("classification")=="recovery" for r in flags),
            "no_slide_flag_post_y_mps":stats([r["post"]["velocity"][1] for r in plain]),
            "no_slide_incoming_vs_post_y_max_mps":max((abs(r["post"]["velocity"][1]-r["incoming_reconstructed"][1]) for r in plain),default=None),
            "flag_with_no_slide_contacts":sum(not r["slide_collisions"] for r in flags),
            "flag_with_positive_incoming_y":sum(r["incoming_reconstructed"][1]>0. for r in flags),
            "flag_with_exact_3mm":sum(r["post_capsule"][0].get("owner")==expected for r in flags),
            "flag_with_exact_6mm":sum(r["post_capsule"][1].get("owner")==expected for r in flags),
            "flag_with_same_floor_ray":sum(r["post_floor_ray"].get("owner")==expected for r in flags),
            "flag_with_all_four_same_wheel_rays":sum(len(r["wheel_support"])==4 and all(t==expected for t in r["wheel_support"]) for r in flags),
            "positive_flag_incoming_y_mps":stats([r["incoming_reconstructed"][1] for r in flags if r["incoming_reconstructed"][1]>0.]),
            "all_flag_incoming_y_mps":stats([r["incoming_reconstructed"][1] for r in flags]),
            "3mm_same_flag_travel_mm":stats([r["post_capsule"][0]["travel_mm"] for r in flags if r["post_capsule"][0].get("owner")==expected]),
            "6mm_same_flag_travel_mm":stats([r["post_capsule"][1]["travel_mm"] for r in flags if r["post_capsule"][1].get("owner")==expected]),
            "3mm_flag_normal_y":stats([r["post_capsule"][0]["normal"][1] for r in flags if r["post_capsule"][0].get("owner")==expected]),
            "control_count":len(controls),"positive_control_incoming_y":sum(r["incoming_reconstructed"][1]>0. for r in controls),
            "control_incoming_y_mps":stats([r["incoming_reconstructed"][1] for r in controls]),
            "recoveries":sum(r["classification"]=="recovery" for r in events),
            "stock_controller_rolling_contact_assigned":any(r["pre"]["rolling_opt_in"] or r["post"]["rolling_opt_in"] for r in events),
        })
    return {"status":"READ_ONLY_SUPPORT_DIAGNOSIS_NOT_ROUTE_APPROVAL",
            "totals": {key:sum(c[key] for c in cases) for key in ["reported_floor_flags","bracket_flags",
                    "flag_with_wall","flag_at_guard_first_contact","flag_recovered_next_tick","flag_with_no_slide_contacts",
                    "flag_with_positive_incoming_y","flag_with_exact_3mm","flag_with_exact_6mm","flag_with_same_floor_ray",
                    "flag_with_all_four_same_wheel_rays","control_count","positive_control_incoming_y"]},
            "notes": ["Incoming world-Y is reconstructed from unchanged stock source and captured pre/post state.",
                      "For no-slide flag frames, exact measured post-Y is reported alongside as independent corroboration.",
                      "A same-pavement sweep does not waive a strict controller floor-state flag.",
                      "Godot normally skips floor snapping during rising velocity: https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html#class-characterbody3d-property-floor-snap-length"],
            "cases":cases}

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native_log",type=Path)
    a=parser.parse_args()
    raw=next(line[len(MARKER):] for line in a.native_log.read_text().splitlines() if line.startswith(MARKER))
    report=summary(json.loads(raw))
    report["raw_json_sha256"]=hashlib.sha256(raw.encode()).hexdigest()
    print(json.dumps(report,indent=2))
