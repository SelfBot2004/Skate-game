"""Recompute true-support plane cuts against the complete native source export."""
import json
import sys
from n05_b03_true_support import run

plan = json.load(open(sys.argv[1]))
rows = json.load(open(sys.argv[2]))
keys = {(r["tile"], r["face_index"]) for r in rows}
assert len(keys) == len(rows) and rows
synthetic = {"selected_faces": [
    {"vertices": r["vertices"], "face_index": i} for i, r in enumerate(rows)],
    "shape": "full_macro_source", "tile_faces": len(rows), "interior_witness": True}
sys.argv.extend(["--mesh", "--probes"])
out = run(plan, synthetic)
changes = out["cut"]["changes"]
out["changes"] = [{**rows[c["face_index"]], "new_faces": c["new_faces"]} for c in changes]
out["strict_witnesses"] = out["cut"].pop("strict_witnesses")
del out["cut"]["changes"]
print(json.dumps(out, separators=(",", ":")))
