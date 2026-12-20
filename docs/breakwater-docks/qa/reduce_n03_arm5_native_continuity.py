#!/usr/bin/env python3
"""Reduce the pinned N03 Arm 5 native read-only continuity separation witness."""
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
from statistics import median
import sys

TAG = "N03_ARM5_CONT "
STOCK = "CLOSED_SURVEYED_NATIVE_RIDE "
ROAD = "N03Arm5Carriageway"
RECEIPT = Path("docs/breakwater-docks/qa/n03-pc27-reach-stock.json")
BASE = "568e9da93f668d0436a3d032568399a232c13f95"


def stats(values, digits=9):
    values = list(values)
    if not values:
        return None
    return dict(min=round(min(values), digits), median=round(median(values), digits),
                max=round(max(values), digits))


def audit_cohort(rows):
    rows = list(rows)
    witness = [r["qa"] for r in rows]
    choices = [q for q in witness if q["rows"]]
    floor = [r for r in rows if r["below"] == ROAD]
    b = {
        "frames": len(rows),
        "downward_same_road": len(floor),
        "world_up_positive": sum(q["world_up"] > 0. for q in witness),
        "incoming_world_up_mps": stats(q["world_up"] for q in witness),
        "incoming_prior_normal_mps": stats(q["normal_up"] for q in witness if q["normal_up"] is not None),
        "post_prior_normal_travel_mm": stats(q["prior_normal_travel_mm"] for q in witness
                                             if q["prior_normal_travel_mm"] is not None),
        "requested_step_m": stats(q["step_m"] for q in choices),
        "frames_same_road_actual_slide": sum(q["slides"] > 0 for q in witness),
        "actual_guard_slides": sum(bool(q["caps"]) for q in witness),
        "wall_frames": sum(q["wall_after"] for q in witness),
        "sampled_frames": len(choices),
        "station_range_m": stats((r["station"] for r in rows), 5),
        "push_coast_vs_brake_frames": dict(Counter("braking" if r["braking"] else r["kind"] for r in rows)),
        "all_three_strips_same_road": [],
        "signed_prior_plane_residual_mm": [],
    }
    for i in range(7):
        totals = [rr[2][i] for q in choices for rr in q["rows"]
                  if rr[0] == ROAD and rr[1][i] == ROAD and rr[2][i] is not None]
        b["all_three_strips_same_road"].append(sum(all(
            rr[0] == ROAD and rr[1][i] == ROAD and rr[2][i] is not None for rr in q["rows"]) for q in choices))
        b["signed_prior_plane_residual_mm"].append(stats(totals))
    return b


def healthy_control(r, group, same_positive=False):
    q0 = r["qa"]
    ans = []
    for h in group:
        q = h["qa"]
        d = abs(h["tick"]-r["tick"])
        if not 1 <= d <= 8 or h["flag"] or h["prior_guard"] or h["below"] != ROAD:
            continue
        if q["caps"] or not q["grounded"] or q["popped"] or q["wall_after"] or h["braking"] != r["braking"]:
            continue
        if abs(q["speed_mps"]-q0["speed_mps"]) > .35 or abs(h["station"]-r["station"]) > .75:
            continue
        if same_positive and not q["world_up"] > 0.:
            continue
        ans.append((d,h["tick"],h))
    return min(ans,key=lambda p:p[:2])[2] if ans else None


def report(log, receipt):
    native_reference = json.loads(receipt.read_text())
    lines = log.read_text().splitlines()
    assert not any(x.startswith(("ERROR:", "SCRIPT ERROR:")) for x in lines), "Native script errors"
    stock, = [x for x in lines if x.startswith(STOCK)]
    digest = hashlib.sha256(stock.encode()).hexdigest()
    assert digest == native_reference["raw_marker_sha256"], (digest,native_reference["raw_marker_sha256"])
    meta = json.loads(stock[len(STOCK):])
    assert meta["stock_controller"] and not meta["qa_contact_assist"] and meta["trial_count"] == 48
    assert meta["scene"].endswith("/n03_pc27_reach/N03PC27ReachQA.tscn")
    assert meta["survey_bounds_m"] == [425.25,500.75]
    actual = [json.loads(x[len(TAG):]) for x in lines if x.startswith(TAG)]
    buckets = defaultdict(list)
    for r in actual:
        q = r["qa"]
        assert q and q["floor_after"] == (not r["flag"]), ("observer must match stock floor",r)
        assert not q["popped"], "Stock QA did not include ollies"
        if q["rows"]:
            assert len(q["rows"]) == 3 and all(len(rr[1]) == len(rr[2]) == 7 for rr in q["rows"])
        buckets[r["name"]].append(r)
    assert len(buckets) == 48, "All native trials must be represented"
    observed = {(r["name"],r["tick"]) for r in actual if r["flag"]}
    original = {(r["name"],e["tick"]) for r in meta["trials"] for e in r["loss_trace"]}
    assert observed == original and len(observed) == 111
    assert sum(bool(r["flag"]) for r in actual) == 111
    assert all(list(sorted(set(r["tick"] for r in ary))) == [r["tick"] for r in ary]
               for ary in buckets.values())
    loss = [r for r in actual if r["flag"]]
    guard_frames = [r for r in actual if r["qa"]["caps"] and not r["prior_guard"]]
    true_caps = [r for r in loss if r["qa"]["caps"]]
    isolated_precontact = [r for r in loss if not r["prior_guard"] and not r["qa"]["caps"] and r["qa"]["grounded"]]
    pre = [r for r in isolated_precontact if not r["qa"]["wall_after"] and r["below"] == ROAD]
    anomalous_pre = [r for r in isolated_precontact if r not in pre]
    unwitnessed = [r for r in loss if not r["prior_guard"] and not r["qa"]["caps"] and not r["qa"]["grounded"]]
    afterguard = [r for r in loss if r["prior_guard"] and not r["qa"]["caps"]]
    assert len(true_caps)+len(pre)+len(anomalous_pre)+len(unwitnessed)+len(afterguard) == len(loss)
    pairs = [(r,healthy_control(r,buckets[r["name"]])) for r in pre]
    pairs = [(r,h) for r,h in pairs if h is not None]
    positive_pairs = [(r,healthy_control(r,buckets[r["name"]],True)) for r in pre if r["qa"]["world_up"]>0.]
    positive_pairs = [(r,h) for r,h in positive_pairs if h is not None]
    before_s496 = [r for r in pre if r["station"]<496.]
    caps_expected = {(r["name"],r["guard_tick"]) for r in meta["trials"] if r["guard_contact"]}
    caps_searched = {(r["name"],r["tick"]) for r in guard_frames}
    sweeps = {(r["name"],e["tick"]):e["capsule_sweep"] for r in meta["trials"] for e in r["loss_trace"]}
    same_surface = [sweeps[r["name"],r["tick"]] for r in pre
                    if sweeps[r["name"],r["tick"]].get("floor") == ROAD]
    return {
        "baseline_source":BASE, "godot":"4.8.stable.official.6b1d9928d","fixed_fps":60,
        "original_stock_marker_sha256":digest,"strict_passes":sum(x["pass"] for x in meta["trials"]),
        "stock_trials":48,"stock_floor_flags":len(loss),"traced_native_frames":len(actual),
        "native_observer_controls":"no controller or scene changes; no actual natural or commanded release in the mounted protocol",
        "spacing": {"lateral_strips_m":[-.18,0.,.18],"time_offsets_ticks":[1,2,3],"world_offsets_m":[.05,.10,.20,.30],
                    "residual":"Same-owner surface height change minus change along previous support plane; negative is retreat.",
                    "sample_counts":"all three lateral strips support the same named road body at datum and offset; residual stats include all individually owned strips."},
        "previously_grounded_same_road_first_losses":audit_cohort(pre),
        "same_road_first_losses_by_trial":dict(sorted(Counter(r["name"] for r in pre).items())),
        "first_losses_before_new_s496":len(before_s496),"first_losses_at_or_after_new_s496":len(pre)-len(before_s496),
        "same_trial_healthy_matching":"Independent nearest healthy frame by absolute tick distance <=8, same trial/brake state, |s delta|<=0.75m and |speed delta|<=0.35 m/s, no wall/cap or prior guard. Record reuse, no statistical independence assumed.",
        "matched_loss_frames":audit_cohort(r for r,h in pairs),"matched_healthy_frames":audit_cohort(h for r,h in pairs),
        "matched_healthy_unique":len({(h["name"],h["tick"]) for r,h in pairs}),
        "matched_positive_up_loss_frames":audit_cohort(r for r,h in positive_pairs),
        "matched_positive_up_healthy_frames":audit_cohort(h for r,h in positive_pairs),
        "matched_positive_up_healthy_unique":len({(h["name"],h["tick"]) for r,h in positive_pairs}),
        "actual_first_cap_contact_frames":audit_cohort(guard_frames),
        "official_first_guard_frames_with_named_slide":len(caps_expected & caps_searched),
        "official_first_guard_frames":len(caps_expected),
        "same_road_first_losses_original_downward_capsule_same_body":len(same_surface),
        "same_road_first_losses_original_downward_capsule_travel_mm":stats(v["travel_mm"] for v in same_surface),
        "same_road_first_losses_original_downward_sweep_lengths_mm":dict(Counter(v["sweep_mm"] for v in same_surface)),
        "actual_guard_contact_owners":dict(sorted(Counter(k for r in guard_frames for k in set(r["qa"]["caps"])).items())),
        "loss_frames_with_real_cap":audit_cohort(true_caps),
        "unwitnessed_continuing_or_not_grounded_flags":len(unwitnessed),
        "after_guard_other_loss_flags":len(afterguard),
        "first_loss_away_from_cap_but_wall_or_other_owner":len(anomalous_pre),
    }


if __name__ == "__main__":
    print(json.dumps(report(Path(sys.argv[1]),RECEIPT),indent=2,sort_keys=True))
