"""Create a closed original-macro probe window from exact native replay."""
import argparse
import json
from pathlib import Path


def make_request(candidate, baseline):
    if candidate["capture_id"] != baseline["capture_id"]:
        raise ValueError("unequal capture identities")
    witnesses = []
    xy = []
    for i, (old, new) in enumerate(zip(baseline["floor_state"], candidate["floor_state"], strict=True)):
        if old == new:
            continue
        if len(old) != 5 or len(new) != 5 or old[:3] != new[:3] or not old[2].endswith("/MacroFormationCollision"):
            raise ValueError(f"mismatch {i} is not a paired macro witness")
        x, _, z = old[3]
        xy.append((x, z))
        witnesses.append(dict(index=i, old=old, new=new))
    start = candidate["splice"]["retained_cut_quads"]
    cuts = candidate["native_cut_vertices_xz"][start:]
    if not cuts or not witnesses:
        raise ValueError("missing downstream cutter or protected witness")
    xy.extend(p for q in cuts for p in q)
    return dict(capture_id=candidate["capture_id"], bounds=[
        min(p[0] for p in xy), min(p[1] for p in xy),
        max(p[0] for p in xy), max(p[1] for p in xy),
    ], witnesses=witnesses, downstream_cut_quads=cuts)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("candidate", type=Path)
    ap.add_argument("baseline", type=Path)
    args = ap.parse_args()
    print(json.dumps(make_request(json.loads(args.candidate.read_text()),
                                 json.loads(args.baseline.read_text())), indent=2))
