"""Screen an independent feather regrade against native measured rim anchors."""
import itertools
import json
import math
from pathlib import Path

QA = Path("docs/breakwater-docks/qa")
LIMIT = .053
WITNESS_MARGIN = .003


def pair_rows(pts):
    for (i, a), (j, b) in itertools.combinations(enumerate(pts), 2):
        distance = math.hypot(b[0]-a[0], b[2]-a[2])
        yield i, j, distance, abs(b[1]-a[1])


def build():
    source = QA / "n04-va-y04-s81-east-rim-grade.json"
    pts = json.loads(source.read_text())["native_east_breakpoints"]
    failures = [(i, j, d, h) for i, j, d, h in pair_rows(pts) if h > LIMIT*d]
    assert len(failures) == 1
    i, j, run, rise = failures[0]
    assert i == len(pts)-2 and j == len(pts)-1
    assert pts[i][3] == pts[j][3] == "N04Arm3RightFeather"
    shift = (rise - (LIMIT-WITNESS_MARGIN)*run)/2
    sign = math.copysign(1., pts[j][1]-pts[i][1])
    fit = [p.copy() for p in pts]
    fit[i][1] += sign*shift
    fit[j][1] -= sign*shift
    peak = max(h/d for _, _, d, h in pair_rows(fit))
    assert peak < LIMIT
    return {
        "scope": "PLAN_ONLY_SEVEN_ANCHORS_NOT_A_NATIVE_SEAM_OR_CONNECTION",
        "grade_limit_percent": 100*LIMIT,
        "violating_pair_zero_based": [i, j],
        "pair_run_mm": 1000*run,
        "original_pair_grade_percent": 100*rise/run,
        "fixed_xz_minimum_symmetric_shift_mm": 500*(rise-LIMIT*run),
        "fixed_height_minimum_extra_run_mm": 1000*(rise/LIMIT-run),
        "test_symmetric_shift_mm": 1000*shift,
        "test_peak_grade_across_all_21_anchor_pairs_percent": 100*peak,
        "test_coordinates": fit,
        "outside_anchors_modified": 0,
        "native_collision_changed": False,
        "credit_m": 0,
    }


if __name__ == "__main__":
    print(json.dumps(build(), indent=2, sort_keys=True))
