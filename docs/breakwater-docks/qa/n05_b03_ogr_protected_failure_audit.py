"""Run from checkout root with system GDAL Python; no terrain modification."""
from functools import reduce
import json
import math
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, "tools/breakwater_qa")
from j17_preflight import polygon
from next_road_spans import point

qa = Path("docs/breakwater-docks/qa")
data = json.loads(subprocess.check_output([
    sys.executable, str(qa / "plan_n05_b03_curved_apron.py")
]))
slabs = data["slabs"]
cutter = reduce(lambda a, b: a.Union(b), [
    polygon([(x, z) for x, _, z in slab]) for slab in slabs
])
assert cutter.IsValid()
native = json.loads((qa / "n05-b03-curved-apron-trial.json").read_text())["native"]
rows = []
for xz, before, after in native["protected_mismatch_examples"]:
    probe = point(xz)
    assert not cutter.Intersects(probe)
    rows.append({
        "xz_m": xz,
        "distance_outside_cut_mm": round(cutter.Distance(probe) * 1000, 6),
        "outcome": "signature_changed" if after else "solid_to_empty",
        "height_delta_mm": round((after[1] - before[1]) * 1000, 6) if after else None,
        "normal_delta": [round(b - a, 9) for a, b in zip(before[2:], after[2:])] if after else None,
    })
assert len(rows) == native["protected_mismatch_count"] == 13
holes = [row for row in rows if row["outcome"] == "solid_to_empty"]
assert len(holes) == 1 and math.isclose(holes[0]["distance_outside_cut_mm"], 7)
print(json.dumps({
    "scope": "OGR distances from archived native failures to unchanged apron cutter",
    "cut_area_m2": round(cutter.GetArea(), 9),
    "cut_cells": len(slabs),
    "minimum_projected_cell_edge_mm": round(1000 * min(
        math.hypot(a[0] - b[0], a[2] - b[2])
        for ring in slabs for a, b in zip(ring, ring[1:] + ring[:1])
    ), 6),
    "protected_failures": rows,
}, indent=2))
