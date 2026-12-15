"""Check a Godot physics QA report; this does not run the game.

Usage: python3 tests/validate_qa_report.py /path/to/physics_qa.json
Exit 0 only for a complete, structurally valid passing five-lane report.
"""
import json
import math
import pathlib
import sys

HEIGHTS = (3, 15, 35, 80, 150)
RUNS = (12, 40, 85, 180, 330)
METRICS = ("elapsed_s", "peak_kmh", "max_airtime_s", "max_impact_mps", "end_z_m")

def number(value):
    return type(value) in (int, float) and math.isfinite(value)

def validate(report):
    if not isinstance(report, list) or len(report) != len(HEIGHTS):
        return ["Expected exactly five ramp results"]
    errors = []
    for height, run, row in zip(HEIGHTS, RUNS, report):
        prefix = f"{height} m:"
        if not isinstance(row, dict):
            errors.append(f"{prefix} expected object")
            continue
        if not number(row.get("height_m")) or row["height_m"] != height:
            errors.append(f"{prefix} incorrect or out-of-order height")
        invalid = [key for key in METRICS if not number(row.get(key))]
        if invalid:
            errors.append(f"{prefix} missing/nonfinite metrics: {invalid}")
        if row.get("passed") is not True:
            errors.append(f"{prefix} engine did not report pass")
        if type(row.get("landings")) is not int or row["landings"] < 1:
            errors.append(f"{prefix} no valid landing count")
        if invalid:
            continue
        if not 0 < row["elapsed_s"] <= 45.1:
            errors.append(f"{prefix} invalid duration")
        if not 7.2 < row["peak_kmh"] <= 270.1:
            errors.append(f"{prefix} speed outside controller acceptance")
        if not 0 <= row["max_airtime_s"] <= row["elapsed_s"]:
            errors.append(f"{prefix} invalid airtime")
        if row["max_impact_mps"] < 0:
            errors.append(f"{prefix} negative impact speed")
        if row["end_z_m"] <= run + 85:
            errors.append(f"{prefix} incomplete runout")
    return errors

def main():
    if len(sys.argv) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    try:
        report = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
        errors = validate(report)
    except (OSError, ValueError) as exc:
        print(f"Cannot read QA report: {exc}", file=sys.stderr)
        return 1
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print("PASS: five complete passing ramp reports; runtime provenance not checked.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
