"""Query the assembled packed J08 mesh, not idealized survey coordinates."""
import argparse
import hashlib
import json
from pathlib import Path

from j08_lattice_remainder import union
from j08_macro_source_cut import area, flatten, poly


def run(path):
    raw = path.read_bytes()
    plan = json.loads(raw)
    full = plan["full"]
    assert plan["ambiguous_boundary_y"] == plan["unknown_boundary_y"] == []

    def footprint(faces):
        return union(poly(flatten(face)) for face in faces)

    new = footprint(face for group in full["downstream"].values() for face in group)
    retained = footprint(face for spec in full["upstream"].values() for face in spec["retained"])
    original_apron = full["upstream"]["TieInCaps"]
    all_macro = footprint(plan["macro"])
    values = {
        "input_sha256": hashlib.sha256(raw).hexdigest(),
        "literal_upstream_overlap_m2": area(new.Intersection(retained)),
        "full_native_macro_window_overlap_m2": area(new.Intersection(all_macro)),
        "retained_terminal_apron_overlap_m2": area(new.Intersection(footprint(original_apron["retained"]))),
        "affected_apron_removed": len(original_apron["original"]) - len(original_apron["retained"]),
        "replacement_macro_ordinals": len(full["replacements"]),
        "new_semantic_faces": {part: len(faces) for part, faces in full["downstream"].items()},
        "new_soft_witnesses": len(plan["soft_probes"]),
        "retained_macro_witnesses": len(plan["macro_witnesses"]),
    }
    assert set(values[k] for k in ("literal_upstream_overlap_m2", "full_native_macro_window_overlap_m2",
                                   "retained_terminal_apron_overlap_m2")) == {0}
    assert all(v["original"] == v["retained"] for k, v in full["upstream"].items() if k != "TieInCaps")
    return values


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("assembled", type=Path)
    args = parser.parse_args()
    print(json.dumps(run(args.assembled), indent=2, sort_keys=True))
