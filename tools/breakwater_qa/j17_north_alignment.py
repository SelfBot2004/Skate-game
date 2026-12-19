"""Verify the candidate J17 plan against the authored E02 north portal."""
import argparse
import json
import math
from pathlib import Path
from j17_preflight import line
from j17_portal_fit import run
from j17_single_owner_screen import screen
from j17_turn_screen import add, left, plan_inputs, screen_kerbs_and_turns

TARGET = Path("docs/breakwater-docks/qa/j17-north-alignment.json")


def assess():
    baseline, _, _, old_arms, _, _ = plan_inputs()
    new, works, reserves, arms, keep, aligned = plan_inputs(True)
    for name in ("south", "west"):
        assert old_arms[name] == arms[name], "unrelated terminals moved"
    p,d,w = arms["north"]
    transverse = left(d)
    def cross_section(inset):
        anchor = add(p,d,inset)
        return line([add(anchor,transverse,-w), add(anchor,transverse,w)])
    expected = 2*w
    # Slight inboard witness to avoid representation-dependent boundary hits.
    actual = cross_section(.0001).Intersection(new).Length()
    outside = cross_section(-.001).Intersection(new).Length()
    assert expected-actual < .00005 and outside < 1e-6
    assert new.IsValid() and new.GetGeometryName() == "POLYGON"
    assert new.Difference(works).GetArea() < 1e-6
    assert new.Difference(keep).GetArea() < 1e-6
    assert all(new.Intersection(r).GetArea() < 1e-6 for r in reserves.values())
    turn = screen_kerbs_and_turns(True)
    kerb = next(x for x in turn["kerb_variants"] if x["radius_m"] == 2.)
    assert kerb["passes_plan"]
    sweeps = [x for x in turn["sweeps"] if x["kerb_return_radius_m"] == 2.]
    grade = run(True)
    source_match = grade["base_formation"]["north"]
    assert source_match["max_cross_section_xz_error_m"] < .00001
    return {"status": "ALIGNED_PLAN_CANDIDATE_ONLY_JUNCTION_HELD",
            "north_frame": aligned["north"],
            "north_chainage_m": aligned["north"]["chainage_m"],
            "north_centre_moved_m": round(math.dist(arms["north"][0], old_arms["north"][0]),7),
            "north_heading_shift_deg": round(math.degrees(math.acos(sum(x*y for x,y in
                                              zip(arms["north"][1],old_arms["north"][1])))),7),
            "north_cross_section_xz_error_m": source_match["max_cross_section_xz_error_m"],
            "north_full_width_m": round(actual,7), "pavement_outside_north_hold_line_m": round(outside,7),
            "new_only_asphalt_m2": round(new.Difference(baseline).GetArea(),7),
            "old_only_asphalt_m2": round(baseline.Difference(new).GetArea(),7),
            "plan_kerb": kerb, "swept_path_witnesses": sweeps,
            "height_trials": grade["trials"],
            "limits": "Plan-only, source match at same portal frame; unchanged Godot fixture. Turns use virtual leads and do not authorize freight or live access."}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--verify", action="store_true")
    cli.add_argument("--sketch", type=Path)
    args = cli.parse_args()
    out = json.dumps(assess(),indent=2) + "\n"
    if args.verify and TARGET.read_text() != out:
        raise SystemExit("North alignment evidence differs")
    if args.sketch:
        args.sketch.write_text(json.dumps(screen(True)[1],separators=(",",":"))+"\n")
    print(out,end="")
