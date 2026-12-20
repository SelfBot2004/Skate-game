import hashlib
import json
import pathlib
import sys

def read_log(path):
    lines = pathlib.Path(path).read_bytes().splitlines()
    markers = [s for s in lines if s.startswith(b"N03_CREST_CONT ")]
    if len(markers) != 1 or any(s.startswith((b"ERROR:", b"SCRIPT ERROR:")) for s in lines):
        raise ValueError(f"Missing/dirty Godot output: {path}")
    line = markers[0]
    value = json.loads(line.split(b" ", 1)[1])
    assert not value["issues"] and len(value["trials"]) == 38
    assert value["fixed_hz"] == 60 and value["version"]["hash"] == "6b1d9928daae3867beddb1110a99468b4b09cf34"
    return value["trials"], hashlib.sha256(line).hexdigest()

on, on_hash = read_log(sys.argv[1])
off, off_hash = read_log(sys.argv[2])
def parity(trials):
    return [{**trial, "onset": {k:v for k,v in trial["onset"].items() if k!="rows_mm"}} for trial in trials]
assert parity(on)==parity(off)
assert all(not t["onset"].get("rows_mm") for t in off)
n03 = json.loads(pathlib.Path(sys.argv[3]).read_text())["previously_grounded_same_road_first_losses"]
e06 = json.loads(pathlib.Path(sys.argv[4]).read_text())
bounds = n03["signed_prior_plane_residual_mm"]
bins = dict()
for cohort in ("stock_pop", "original_sharp", "rounded_true"):
    trials = [t for t in on if t["landed"] and (cohort=="stock_pop" and t["jump_input"] or cohort=="original_sharp" and t["profile"]=="convex_grid" or cohort=="rounded_true" and t["profile"].startswith("rounded_"))]
    assert trials and all(t["spawn_grounded"] and t["side_ticks"]==t["wrong_owner"]==0 for t in trials)
    assert all(len(t["onset"]["rows_mm"])==3 and len(t["onset"]["offsets_m"])==7 for t in trials)
    groups = []
    for i, bound in enumerate(bounds):
        sample = [[row[i] for row in t["onset"]["rows_mm"]] for t in trials]
        assert all(len(strip)==3 and None not in strip for strip in sample)
        mins = [min(strip) for strip in sample]
        maxs = [max(strip) for strip in sample]
        groups.append({"synthetic_mm": [min(mins),max(maxs)], "all_three_inside_native_interval": sum(bound["min"]<=lo<=hi<=bound["max"] for lo,hi in zip(mins,maxs))})
    bins[cohort] = {"count":len(trials),"air_ticks":[min(t["longest_air_ticks"] for t in trials),max(t["longest_air_ticks"] for t in trials)],"paired_gap_m":[min(t["release_gap_m"] for t in trials),max(t["release_gap_m"] for t in trials)],"witness":groups}
slow = [t for t in on if t["profile"].startswith("rounded_") and t["initial_speed_m_s"]==4.15]
assert len(slow)==8 and not any(t["landed"] for t in slow)
result = {"source":"1b8c48f13da6a429bf453a84ccc053f509dcc9e4",
          "engine":"4.8.stable.official.6b1d9928d", "ticks_hz":60,
          "raw_marker_sha256":{"rays_on":on_hash,"rays_off":off_hash},
          "trial_parity_excluding_three_strip_measurements":True,
          "horizons":["1 prior observed horizontal step","2 prior observed horizontal steps","3 prior observed horizontal steps","0.05 m","0.10 m","0.20 m","0.30 m"],
          "native_n03_first_loss_ranges_mm":bounds,"e06_published_native_cohorts_no_forward_strip_data":e06["cohorts"],
          "qualified_controls":bins,"slow_rounded_count":8,"slow_rounded_confirmed_release":0,"trials":on}
pathlib.Path(sys.argv[5]).write_text(json.dumps(result,separators=(",",":"),sort_keys=True)+"\n")
print(json.dumps(bins))
