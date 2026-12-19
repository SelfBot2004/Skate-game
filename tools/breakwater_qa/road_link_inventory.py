"""Screen every interspan road gap on the held staging ledger, never authorize a weld."""
import argparse
import json
from collections import Counter
from decimal import Decimal
from pathlib import Path

from next_road_spans import (
    ADVISORY, CAP, CLEAR, CROSSING_BUFFER, JUNCTION_BUFFER, LAYOUTS,
    footprint_checks, geometry, get, line, point, polygon, registered_buffers, site,
)

OUTPUT = Path("docs/breakwater-docks/qa/road-link-inventory.json")
STEP = .10
FULL = 2.61
PLANS = {
    "asphalt_kerbs_only": (.16, .16),
    "both_1p8m_footways": (FULL, FULL),
    "plus_offset_footway": LAYOUTS["left_walk"],
    "minus_offset_footway": LAYOUTS["right_walk"],
}
TRIALS = {("N08", 42.25, 47.5): "BreakwaterR74N08JoinTrialQA.tscn"}


def build(step=STEP):
    traffic = get("R7_2_Traffic_and_Detail_Register.json")
    survey = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    overlay = get("R7_4_Integration_and_Stunt_Register.json")
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    ledger = get("R74_Road_Staging_Public_Handoff.json")
    profile = {r["id"]: r["stations_m_x_z_y"] for r in survey["road_profiles"]}
    profile.update({r["id"]: r["stations_m_x_z_y"] for r in overlay["terrain_profile_overrides"]})
    road_map = {r["road"]: r for r in traffic["roads"]}
    if not set(ledger).issubset(road_map):
        raise ValueError("Unregistered road in staging ledger")
    spatial = {}
    for rec in plan["items"]:
        g = site(rec) if rec["layer"] not in ADVISORY else None
        if g is not None and not g.IsEmpty():
            spatial[rec["id"]] = g if g.IsValid() else g.MakeValid()
    for rec in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(rec["ends"]):
            spatial[f'{rec["id"]}:{i+1}'] = line(ends).Buffer(.50, 16)
    for rec in traffic["junctions"]:
        spatial[rec["id"]] = point(rec["point_xz"]).Buffer(.75, 16)
    for rec in overlay["ground_stunt_assembly_register"]:
        spatial["R74:" + rec["id"]] = polygon(rec["envelope_polygon_xz"])
        spatial["R74-link:" + rec["id"]] = line(rec["access_link_xz"]).Buffer(.30, 16)
    widened = registered_buffers(traffic)
    rows = []
    for road_id, pieces in sorted(ledger.items()):
        road = road_map[road_id]
        variants = spatial | widened.get(road_id, {})
        guards = [(k, p, p.GetEnvelope()) for k, p in variants.items() if k != road_id]
        spans = sorted(tuple(r["s_m"]) for r in pieces)
        for (left_start, a), (b, right_end) in zip(spans, spans[1:]):
            if b < a:
                raise ValueError(f"Overlapping ledger spans on {road_id}: {a}, {b}")
            if b == a:
                # Retain touching ledger boundaries: closed scenes still don't prove a weld.
                raise ValueError(f"Touching ledger spans require separate transition audit on {road_id}: {a}")
            if not profile[road_id][0][0] <= left_start - CAP < right_end + CAP <= profile[road_id][-1][0]:
                raise ValueError(f"Trial formation would extrapolate beyond {road_id}'s survey")
            item = dict(id=f"{road_id}:{a:g}-{b:g}", road=road_id, gap_m=[a, b],
                        added_length_m=float(Decimal(str(b))-Decimal(str(a))),
                        neighboring_spans_m=[[left_start, a], [b, right_end]])
            ranges = {"gap_only": (a, b), "rebuild_both_with_feathers": (left_start-CAP, right_end+CAP)}
            outcomes = {}
            for key, (lo, hi) in ranges.items():
                holds = [[s["from_m"], s["to_m"]] for s in road["sections"]
                         if s["type"] == "hold" and s["from_m"] < hi and s["to_m"] > lo]
                data = {"bounds_s_m": [lo, hi], "section_holds": holds}
                for name, (left, right) in PLANS.items():
                    h = road["width_m"]/2
                    g = geometry(profile[road_id], lo, hi, h+left, h+right, step)
                    nearest = footprint_checks(g, guards, 3.) if g is not None else []
                    clashes = [n for d, n in nearest if d < CLEAR]
                    data[name] = {"valid_polygon": g is not None, "below_clearance": clashes,
                                  "nearest": [{"id": n, "clearance_m": round(d, 5)} for d, n in nearest[:3]],
                                  "passes_plan_screen": g is not None and not clashes and not holds}
                outcomes[key] = data
            item["screen"] = outcomes
            prior = TRIALS.get((road_id, a, b))
            gap = outcomes["gap_only"]
            rebuilt = outcomes["rebuild_both_with_feathers"]
            if prior:
                result = "existing_outer_capped_trial_only"
                item["existing_trial"] = prior
            elif rebuilt["section_holds"]:
                result = "blocked_by_registered_section_hold"
            elif rebuilt["both_1p8m_footways"]["passes_plan_screen"]:
                result = "full_width_plan_candidate"
            elif rebuilt["asphalt_kerbs_only"]["passes_plan_screen"]:
                result = "needs_footway_or_edge_redesign"
            elif gap["asphalt_kerbs_only"]["passes_plan_screen"]:
                result = "needs_local_tie_in_ownership_resolution"
            else:
                result = "blocked_by_core_envelope_or_invalid_geometry"
            item["reading"] = result
            rows.append(item)
    return {
        "status": "COMPLETE_INTERSPAN_INVENTORY_NO_ROUTE_APPROVAL",
        "staged_roads": len(ledger), "survey_roads": len(road_map),
        "staged_spans": sum(map(len, ledger.values())),
        "same_road_internal_gaps": len(rows),
        "same_road_internal_gap_length_m": round(sum(x["added_length_m"] for x in rows), 3),
        "by_reading": dict(sorted(Counter(x["reading"] for x in rows).items())),
        "junctions_held_separate": len(traffic["junctions"]),
        "crossings_held_separate": len(traffic["physical_crossing_candidates"]),
        "junction_ids_held": sorted(r["id"] for r in traffic["junctions"]),
        "crossing_ids_held": sorted(r["id"] for r in traffic["physical_crossing_candidates"]),
        "parameters": dict(station_step_m=step, clearance_m=CLEAR, endpoint_feather_m=CAP,
                           own_junction_buffer_m=JUNCTION_BUFFER,
                           own_crossing_segment_buffer_m=CROSSING_BUFFER),
        "limits": "Complete only for gaps between adjacent existing ledger spans, not road ends or entirely unbuilt roads. These plan polygons use nominal widths and do not test actual terrain ownership, shelves, changed/asymmetric prior layouts, barriers or riders. A clear nominal case is a test candidate only. The N08 trial does not change ledger totals. Junctions and crossings remain separate held scopes.",
        "gaps": rows,
    }


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify", action="store_true")
    a = p.parse_args()
    report = build()
    rows = report.pop("gaps")
    # Keep machine-readable per-gap evidence compact for public handoff.
    result = (json.dumps(report, indent=2)[:-2] + ',\n  "gaps": [\n'
              + ",\n".join("    " + json.dumps(r, separators=(",", ":")) for r in rows)
              + "\n  ]\n}\n")
    if a.verify and result != OUTPUT.read_text():
        raise SystemExit("Same-road gap inventory changed")
    print(result, end="")


if __name__ == "__main__":
    main()
