"""Summarize real stock runs of both held N08 previews; do not change strict gates."""
import argparse
import json
from collections import Counter
from pathlib import Path

def analyze(file, span, baseline, hard, expected):
    lines=Path(file).read_text().splitlines()
    assert not any(line.startswith(("ERROR:", "SCRIPT ERROR:")) for line in lines)
    raw,=[json.loads(line.removeprefix("ROAD_BATCH_STOCK ")) for line in lines if line.startswith("ROAD_BATCH_STOCK ")]
    row,=raw["spans"]
    assert row["id"]==span and raw["stock_controller"]
    trials=row["trials"]
    assert len(trials)==30 and raw["held_trials"]==12
    former=json.loads((Path("docs/breakwater-docks/qa")/baseline).read_text())["spans"][0]["trials"]
    by_name={t["name"]:t for t in trials}
    stable_fields=("pass","goal_reached","exact_guard","guard_tick","floor_losses","wheel_ray_misses","all_tires_over_5mm","off_body")
    control_deltas={t["name"]:[key for key in stable_fields if by_name[t["name"]].get(key)!=t.get(key)] for t in former}
    strict=Counter(t["kind"] for t in trials if t["pass"])
    floor=Counter()
    captured=0
    maximum=None
    brake_probe={"before_or_trigger_frame":[],"after_brake_command":[]}
    minimum_off_cap=None
    for t in trials:
        for tr in t.get("loss_trace",[]):
            captured+=1
            floor["first_guard_tick" if tr["tick"]==t["guard_tick"] else "other_tick"]+=1
            if t["kind"]=="brake":
                assert t["guard_tick"]==-1 and not t["side_contacts"]
                # Stock controller applies its brake on the tick *after* reaching this target.
                dir_lower="lower s" in t["name"]
                trigger=hard[0]+6. if dir_lower else hard[1]-6.
                before=(tr["station"]>=trigger if dir_lower else tr["station"]<=trigger)
                key="before_or_trigger_frame" if before else "after_brake_command"
                brake_probe[key].append(dict(trial=t["name"],station=tr["station"],trigger_station=trigger,
                    metres_before_threshold=abs(trigger-tr["station"]) if before else -abs(trigger-tr["station"])))
                d=min(abs(tr["station"]-hard[0]),abs(tr["station"]-hard[1]))
                minimum_off_cap=min(minimum_off_cap if minimum_off_cap is not None else d,d)
            sweep=tr.get("capsule_sweep",{})
            if sweep.get("floor")==span+"Carriageway":
                floor["same_carriageway_capsule_sweep"]+=1
                maximum=max(maximum or 0.,sweep["travel_mm"])
    assert captured==raw["floor_flags"],"truncated floor-flag evidence"
    if expected: assert raw["exact_guard_stops"]==12
    return dict(span=span,minimum_brake_candidate_distance_to_hard_end_m=minimum_off_cap,brake_trial_station_probe=brake_probe,baseline_case_gate_deltas=control_deltas,strict_by_test=strict,floor_flag_categories=floor,maximum_same_pavement_sweep_mm=maximum,
        wheel_ray_misses=sum(t.get("wheel_ray_misses",0) for t in trials),
        all_tire_gap_frames=sum(t.get("all_tires_over_5mm",0) for t in trials),
        off_body_trials=sum(bool(t.get("off_body")) for t in trials),
        minimum_exact_stop_margin_m=min((t["stop_margin_m"] for t in trials if t.get("exact_guard")),default=None),
        full_stock_results=raw)

p=argparse.ArgumentParser()
p.add_argument("north")
p.add_argument("south")
p.add_argument("--check-caps",action="store_true")
a=p.parse_args()
print(json.dumps(dict(scope="Opt-in stock acceptance evidence only; thresholds unchanged and routes remain held.",
    north=analyze(a.north,"N08WestShiftApproach","n08-crossing-approaches-stock.json",[88.75,153.25],a.check_caps),
    south=analyze(a.south,"N08J06","n08-j06-held-stock.json",[13.75,72.25],a.check_caps)),indent=2))
