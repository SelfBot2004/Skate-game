#!/usr/bin/env python3
"""Re-run checkpoint 09 documented native route cases against both closed scenes."""
import argparse
import json
import subprocess
from pathlib import Path

ap = argparse.ArgumentParser()
ap.add_argument("project", type=Path)
ap.add_argument("evidence", type=Path)
ap.add_argument("--candidate", default="res://examples/breakwater_r74/BreakwaterR74ClosedSectorsQA.tscn",
                help="Also accept an optional installed private combined fixture")
args = ap.parse_args()
project = args.project.resolve()
evidence = args.evidence.resolve()
evidence.mkdir(parents=True, exist_ok=True)
scene = args.candidate
if not scene.startswith("res://") or not (project / scene.removeprefix("res://")).is_file():
    ap.error("Candidate must be an existing res:// scene in this project")

def read_report(output, marker):
    for line in reversed(output.splitlines()):
        if line.startswith(marker):
            return json.loads(line[len(marker):])
    raise ValueError(f"Missing {marker!r}")

report = []
for label, data, script, expected_code, expected_pass, flags in [
    ("north_strict", "k316_north_route.json", "breakwater_r74_k316_north_native_ride.gd", 0, 18, []),
    ("north_wider_assisted", "k316_north_wider_route.json", "breakwater_r74_k316_ride_gate.gd", 0, 24, []),
    ("north_wider_unassisted", "k316_north_wider_route.json", "breakwater_r74_k316_ride_gate.gd", 1, 18, ["--unassisted"]),
]:
    spec = json.loads((project / "tests/data" / data).read_text())
    results = []
    for phase in ["original", "combined"]:
        if phase == "combined":
            spec["scene"] = scene
            if scene == "res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn":
                # Original specs keep their H03 void checks. The whole scene
                # intentionally installs that exact held-floor shell; verify
                # it at all original void witnesses without weakening travel.
                spec["held_bowl_shell_probes"] = spec.pop("held_empty_probes", [])
        local = evidence / f"{label}_{phase}.json"
        local.write_text(json.dumps(spec))
        cmd = ["godot","--headless","--path",str(project),"--disable-render-loop","--fixed-fps","60","--script",f"tests/{script}","--",str(local),*flags]
        run = subprocess.run(cmd, capture_output=True,text=True,timeout=120,check=False)
        output = run.stdout + run.stderr
        (evidence / f"{label}_{phase}.log").write_text(output)
        result = read_report(output,"NATIVE_SITE_ROUTE ")
        result.pop("scene")
        results.append((run.returncode,result))
    a,b = results
    diffs = [k for k in a[1] if a[1][k] != b[1].get(k)]
    details = a[1].get("results",a[1].get("trials",[]))
    if not isinstance(details,list):
        raise TypeError("Per-trial details absent")
    report.append({"suite":label,"expected_exit":expected_code,"baseline_exit":a[0],"candidate_exit":b[0],"exact_record_match":not diffs,
        "changed_fields":diffs,"passes":sum(bool(x.get("pass",False)) for x in details),"trials":len(details),"expected_pass":expected_pass,
        "errors":a[1].get("errors",[])})
(evidence / "ride_ab_summary.json").write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report))
raise SystemExit(not all(x["expected_exit"] == x["baseline_exit"] == x["candidate_exit"] and x["exact_record_match"] and x["passes"] == x["expected_pass"] and x["trials"] > 0 for x in report))
