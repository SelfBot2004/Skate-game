"""Summarise the stock fixed-step rider under pure XZ translation."""
import argparse
import json
from pathlib import Path

TAG = "E03_SYNTHETIC_SUPPORT_AB "
SHIFTS = ([0, 0], [-110, 90], [110, -90])
PROFILES = ("flat_grid", "grade_only_grid", "crown_only_grid", "graded_grid")


def record(log):
    rows = [json.loads(x[len(TAG):]) for x in Path(log).read_text().splitlines()
            if x.startswith(TAG)]
    if len(rows) != 1:
        raise ValueError("Expected exactly one Godot factorial result in " + str(log))
    return rows[0]


def summarise(arms):
    if tuple(x["translation_xz"] for x in arms) != SHIFTS:
        raise ValueError("Wrong translation arms or order")
    if any(x["issues"] or x["fixed_hz"] != 60 or x["engine"] != arms[0]["engine"]
           or set(x["results"]) != set(PROFILES) for x in arms):
        raise ValueError("Invalid stock test scope")
    result = {}
    for profile in PROFILES:
        rows = [x["results"][profile] for x in arms]
        checks = []
        for a in rows:
            if a["preflight_rays"] != 45 or a["triangles"] != 576 or len(a["trials"]) != 12:
                raise ValueError("Incomplete collider or trial coverage")
            by_trial = {}
            for t in a["trials"]:
                key = (t["dir"], t["initial_speed_m_s"], t["offset"])
                if key in by_trial or t["owner_failures"] or t["side_ticks"] or not all(
                    d["exact_owner"] for d in t["drops"]
                ):
                    raise ValueError("Invalid owner, side, or duplicate trial")
                by_trial[key] = (t["ticks"], tuple((d["tick"], d["from_floor"]) for d in t["drops"]))
            checks.append(by_trial)
        if not all(x.keys() == checks[0].keys() for x in checks[1:]):
            raise ValueError("Missing rider trials in translation arms")
        members = []
        for key in sorted(checks[0]):
            signatures = [x[key] for x in checks]
            if any(t[1] for t in signatures) or signatures[0] != signatures[1] or signatures[0] != signatures[2]:
                members.append({"dir":key[0],"speed_m_s":key[1],"lateral_m":key[2],
                                "sample_ticks":[t[0] for t in signatures],
                                "drops":[list(t[1]) for t in signatures]})
        result[profile] = {
            "total_samples": [sum(t[0] for t in x.values()) for x in checks],
            "floor_flags": [sum(len(t[1]) for t in x.values()) for x in checks],
            "same_per_trial_drop_signatures": all(checks[0][k][1] == checks[1][k][1] == checks[2][k][1] for k in checks[0]),
            "changed_or_notable_trials": members,
        }
    return {"scope":"synthetic translation only; stock rider unchanged",
            "fixed_hz":60,"engine":arms[0]["engine"],"xz_translation_m":SHIFTS,
            "profiles":result}


def encoding_comparison(arms, baked):
    if baked.get("position_encoding") != "baked_vertices" or arms[1].get("position_encoding"):
        raise ValueError("Expected baked and translated-transform encodings")
    a = summarise(arms)["profiles"]
    b = summarise((arms[0], baked, arms[2]))["profiles"]
    result = {}
    for profile in PROFILES:
        same = a[profile]["changed_or_notable_trials"]
        alt = b[profile]["changed_or_notable_trials"]
        pairs = []
        baseline = {(x["dir"], x["speed_m_s"], x["lateral_m"]): x for x in same}
        moved = {(x["dir"], x["speed_m_s"], x["lateral_m"]): x for x in alt}
        for key in sorted(baseline.keys() | moved.keys()):
            x = baseline.get(key, {"drops": [[], [], []]})
            y = moved.get(key, {"drops": [[], [], []]})
            xx = [(t, f) for t, f in x["drops"][1]]
            yy = [(t, f) for t, f in y["drops"][1]]
            if xx or yy:
                pairs.append({"dir":key[0],"speed_m_s":key[1],"lateral_m":key[2],
                              "body_transform_drops":xx,"baked_vertex_drops":yy,
                              "shared_signature_count":len(set(xx)&set(yy))})
        result[profile] = {
            "samples": [a[profile]["total_samples"][1], b[profile]["total_samples"][1]],
            "flags": [a[profile]["floor_flags"][1], b[profile]["floor_flags"][1]],
            "notable_trials":pairs,
        }
    return {"scope":"same synthetic world triangles; shifted StaticBody vs baked XZ offsets",
            "translation_xz_m":SHIFTS[1],"fixed_hz":60,"profiles":result}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("logs", nargs=3)
    cli.add_argument("--baked", type=Path)
    args=cli.parse_args()
    arms=tuple(record(x) for x in args.logs)
    result=encoding_comparison(arms, record(args.baked)) if args.baked else summarise(arms)
    print(json.dumps(result,sort_keys=True,separators=(",",":")))
