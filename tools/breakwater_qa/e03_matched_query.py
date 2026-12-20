"""Reduce two encoding probes at the same stock poses without recategorizing contact."""
import argparse
import json
import math
from pathlib import Path


def records(path, name):
    tag = name + " "
    return [json.loads(x[len(tag):]) for x in path.read_text().splitlines() if x.startswith(tag)]


def reduce(path):
    results, = records(path, "E03_SYNTHETIC_SUPPORT_AB")
    if results["issues"] or results["fixed_hz"] != 60 or results["translation_xz"] != [-110, 90]:
        raise ValueError("Invalid matched query run")
    snapshots = records(path, "E03_MATCHED_QUERY")
    by_run = {(q["profile"], q["speed"]):q["rows"] for q in snapshots}
    if len(snapshots)!=4 or set(by_run)!={
        (p,v) for p in ("grade_only_grid","graded_grid") for v in (2.17,4.15)
    }:
        raise ValueError("Incomplete matched profiles")
    rows = []
    for (profile,speed), samples in sorted(by_run.items()):
        state = next(t for t in results["results"][profile]["trials"] if t["initial_speed_m_s"]==speed)
        if state["owner_failures"] or state["side_ticks"] or any(not d["exact_owner"] for d in state["drops"]):
            raise ValueError("Changed stock support or wall state")
        expected = [x["tick"] for x in state["drops"] if x["from_floor"]]
        actual = [q["tick"] for q in samples if q["fell"]]
        if expected != actual:
            raise ValueError("Stock loss timeline inconsistent with paired witnesses")
        cohorts = {}
        for fell in (False,True):
            subgroup=[x for x in samples if x["fell"]==fell]
            group={}
            for name in ("forward","before_down","goal_recover"):
                pairs=[p["pairs"][name] for p in subgroup]
                paired=[(a,b) for a,b in pairs if a and b]
                if any(t and not t[0] for pair in pairs for t in pair):
                    raise ValueError("Non-fixture collision query")
                group[name]=dict(
                    both_hit=len(paired), neither_hit=sum(not (a or b) for a,b in pairs),
                    different_hit_status=sum(bool(a)!=bool(b) for a,b in pairs),
                    different_complete_signature=sum(a!=b for a,b in pairs),
                    max_y_travel_delta_um=max((abs(a[2][1]-b[2][1])*1e6 for a,b in paired),default=0.),
                    max_normal_vector_delta=max((math.dist(a[1],b[1]) for a,b in paired),default=0.))
            cohorts["stock_lost_floor" if fell else "stock_retained_floor"]=dict(samples=len(subgroup),queries=group)
        rows.append(dict(profile=profile,speed_m_s=speed,loss_ticks=actual,cohorts=cohorts))
    return dict(scope="same-pose synthetic query RIDs; not stock solver instrumentation or a fix",
                engine=results["engine"],physics_hz=results["fixed_hz"],
                translation_xz_m=results["translation_xz"],measurements=rows)


if __name__=="__main__":
    args=argparse.ArgumentParser(description=__doc__)
    args.add_argument("log", type=Path)
    print(json.dumps(reduce(args.parse_args().log),indent=2,sort_keys=True))
