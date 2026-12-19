#!/usr/bin/env python3
"""Deterministically account for unique road lengths from this fixture pass."""
import argparse
import json
from pathlib import Path
from road_completion_progress import MANIFEST, QA, native_clean, path_evidence, pick, report

PASS = QA / "road-link-pass-evidence.json"
RESULT = QA / "road-link-pass-progress.json"

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify", action="store_true")
    a = p.parse_args()
    evidence = json.loads(PASS.read_text())
    previous = json.loads(MANIFEST.read_text())["accepted_spans"]
    current = evidence["new_spans"]
    normalized = []
    for row in current:
        if "measured_length_evidence" not in row:
            normalized.append(row)
            continue
        row = dict(row)
        length = row.pop("measured_length_evidence")
        native = path_evidence(row["geometry"]["file"])
        assessed = path_evidence(length["file"])
        native_clean(native, row["geometry"]["file"])
        assert pick(assessed,length["chainage_field"]) == row["new_s_m"]
        # The footprint witness records actual exported hard chainage; native
        # floor and cap files are still mandatory for acceptance.
        assert pick(assessed,length["metres_field"]) == sum(
            float(b)-float(a) for a,b in [row["new_s_m"]])
        native_clean(path_evidence(row["barriers"]["file"]),row["barriers"]["file"])
        # report() validates exact chainage uniqueness, using this separate
        # bundle which points to both physical scene and exported proof.
        row["geometry"] = {"file": row.pop("combined_length_proof"),"metres_field":"new_metres"}
        normalized.append(row)
    base = report(previous)
    all_rows = report(previous + normalized)
    delta = sum(r["unique_new_m"] for r in all_rows["counted_rows"][len(previous):])
    out = json.dumps({
        "compared_to_checkpoint": evidence["compared_to_checkpoint"],
        "scope": all_rows["scope"],
        "verified_added_road_m": delta,
        "old_tested_closed_preview_total_m": base["tested_closed_preview_total_m"],
        "tested_closed_preview_total_m": all_rows["tested_closed_preview_total_m"],
        "still_unbuilt_m": all_rows["still_unbuilt_m"],
        "still_unbuilt_inside_registered_holds_m": all_rows["still_unbuilt_inside_registered_holds_m"],
        "counted_rows": all_rows["counted_rows"][len(previous):],
        "junctions": evidence["junctions"],
        "remaining_by_road": all_rows["remaining_by_road"],
    }, indent=2) + "\n"
    if a.verify and RESULT.read_text() != out:
        raise SystemExit("Closed-road link inventory differs from its native evidence.")
    print(out, end="")

if __name__ == "__main__":
    main()
