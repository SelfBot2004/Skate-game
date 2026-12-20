"""Compare independent J08 checkpoint logs without rounding or tolerances."""
import json
import sys
from decimal import Decimal
from pathlib import Path

EXPECTED_STATIONS = (386.5, 387, 390, 393, 394, 394.20, 394.5, 395,
                     396, 397, 398, 399, 400, 402)
EXPECTED = [
    (Decimal(str(s)), Decimal(str(u)))
    for s in EXPECTED_STATIONS
    for u in ([-6.3, -5.1, 5.1, 6.3] + ([-4.1, -3.55, -2, 0, 2, 3.55, 4.1]
                                             if s < 394.25 else []))
]


def read_marker(contents, marker):
    rows = [line[len(marker)+1:] for line in contents.splitlines()
            if line.startswith(marker + " ")]
    if len(rows) != 1:
        raise ValueError(f"expected exactly one {marker} checkpoint")
    return json.loads(rows[0], parse_float=Decimal)


def compare(candidate, baseline):
    errors = list(candidate["errors"])
    if not candidate["capture_id"] or candidate["capture_id"] != baseline["capture_id"]:
        errors.append("missing or mismatched exact checkout/patch/engine capture ID")
    if candidate["checks"] != 393 or candidate["cap_hits"] != 84:
        errors.append("incomplete candidate checks or physical cap hits")
    if not candidate["native_cut_vertices_xz"]:
        errors.append("candidate native cuts missing")
    old, new = baseline["cap_state"], candidate["cap_state"]
    if not old or set(old) != set(new):
        errors.append("missing, extra or empty old cap key set")
    for key in old:
        if old[key] != new.get(key):
            errors.append(f"exact original cap {key}")
    before, after = baseline["floor_state"], candidate["floor_state"]
    # The canonical checks are ordered, not a position-keyed dict.
    # Native full-precision decimal formatting can differ minimally from
    # decimal station literals; check the count and order against each other.
    if len(before) != len(EXPECTED) or len(after) != len(EXPECTED):
        errors.append("incomplete exterior station array")
    for i, (old_row, new_row) in enumerate(zip(before, after)):
        if old_row != new_row:
            errors.append(f"retained outside or upstream floor {i}: {old_row} != {new_row}")
    return errors


def main():
    try:
        candidate = read_marker(Path(sys.argv[1]).read_text(), "J08_CANDIDATE")
        baseline = read_marker(Path(sys.argv[2]).read_text(), "J08_BASELINE")
        errors = compare(candidate, baseline)
    except (ValueError, KeyError, TypeError, OSError, IndexError) as error:
        errors = [str(error)]
    print(json.dumps({"passed": not errors, "errors": errors}))
    return bool(errors)


if __name__ == "__main__":
    sys.exit(main())
