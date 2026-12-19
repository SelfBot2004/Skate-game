"""Record exact stock trace windows without changing or reclassifying strict acceptance."""
import argparse
import json
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("log")
a=p.parse_args()
lines=Path(a.log).read_text().splitlines()
assert not any(l.startswith(("ERROR:", "SCRIPT ERROR:")) for l in lines)
raw,=[json.loads(l.split(" ",1)[1]) for l in lines if l.startswith("ROAD_BATCH_STOCK ")]
windows=[json.loads(l.split(" ",1)[1]) for l in lines if l.startswith("N08_RIDER_WINDOW ")]
trial,control=raw["spans"][0]["trials"]
assert raw["trial_count"]==2 and len(windows)==raw["floor_flags"]
assert all(w["window"][1]["tick"]==w["lost_tick"] for w in windows)
lost=[w["window"][1] for w in windows]
print(json.dumps(dict(scope="Specifically matched stock centre-lane approach and opposite control; diagnostic only.",
    first_lower_case_flags=trial["floor_losses"],opposite_control_flags=control["floor_losses"],
    positive_entering_vertical_velocity=sum(e["vel_before"][1]>0 for e in lost),
    positive_post_tick_vertical_velocity=sum(e["vel_after"][1]>0 for e in lost),
    nonbraking_loss_frames=sum(e["throttle_before"]>=0 for e in lost),
    contactless_loss_frames=sum(e["slide_contacts_after"]==0 for e in lost),
    grounded_previous_frame=sum(w["window"][0]["floor_after"] for w in windows),
    grounded_next_frame=sum(w["window"][2]["floor_after"] for w in windows),
    unchanged_exact_support_frames=sum(e["same_floor_sweep"].get("floor")=="N08J06Carriageway" for e in lost),
    captured_windows=windows,strict_stock_results=raw),indent=2))
