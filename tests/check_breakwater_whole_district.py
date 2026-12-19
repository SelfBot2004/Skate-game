#!/usr/bin/env python3
"""Reproduce the merged closed district test matrix with isolated Godot processes."""
import argparse
import concurrent.futures
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

SCENE = "res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn"
PREFIX = "res://examples/breakwater_r74/"
FAILURE_LOG = re.compile(r"(?m)^(?:SCRIPT ERROR|ERROR):")


def report(data, prefix):
    matches = [line[len(prefix):] for line in data.splitlines() if line.startswith(prefix)]
    if not matches:
        raise ValueError(f"No native marker {prefix!r}")
    return json.loads(matches[-1])


def fresh_evidence(path, message):
    if path.exists() and (not path.is_dir() or any(path.iterdir())):
        raise SystemExit(message)
    path.mkdir(parents=True, exist_ok=True)


def run(args):
    project = args.project.resolve()
    evidence = args.evidence.resolve()
    if not (project / "project.godot").is_file():
        raise SystemExit("Project directory needs a project.godot.")
    fresh_evidence(evidence, "Use an empty evidence directory.")
    godot = shutil.which("godot")
    if not godot:
        raise SystemExit("Godot 4.8 must be available on PATH.")
    engine = [godot, "--headless", "--path", str(project)]
    native = [*engine, "--disable-render-loop", "--fixed-fps", "60", "--script"]

    def proc(label, command, seconds=190):
        with tempfile.TemporaryDirectory(prefix="skatelab-whole-qa-") as root:
            env = os.environ.copy()
            for key in ("XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME"):
                tmp = Path(root) / key
                tmp.mkdir()
                env[key] = str(tmp)
            try:
                job = subprocess.run(command,cwd=project,env=env,timeout=seconds,
                                     stdout=subprocess.PIPE,stderr=subprocess.STDOUT,check=False)
                data, code = job.stdout, job.returncode
            except subprocess.TimeoutExpired as exc:
                data, code = (exc.stdout or b"") + b"\nQA timed out\n", 124
            (evidence / f"{label}.log").write_bytes(data)
            out = data.decode("utf-8",errors="replace")
            return out,code,len(FAILURE_LOG.findall(out))

    stats = []
    def make(label, script, parameters=(), expected=0, check=None):
        def call():
            result, rc, errors = proc(label,[*native,script,"--",*parameters])
            valid = rc == expected and errors == 0
            note = None
            if check:
                try:
                    valid = check(result) and valid
                except (ValueError,KeyError,TypeError) as err:
                    note = str(err)
                    valid = False
            return (label,result,{"gate":label,"native_exit":rc,"expected_exit":expected,
                                  "engine_errors":errors,"pass":valid,"note":note})
        return call

    def native_h03_valid(data, n, expected):
        row = report(data,"H03_NATIVE_RIDE ")
        return (row["scene"] == SCENE and row["without_roll_assist"] and len(row["results"]) == n and
                sum(bool(v["pass"]) for v in row["results"]) == expected and len(row["holds"]) == 12 and
                all(v["pass"] for v in row["holds"]) and all(v["stopped"] for v in row["results"]))

    def run_h03_case(basename, n, expected):
        data = json.loads((project / "tests/data" / (basename+".json")).read_text())
        data["scene"] = SCENE
        spec = evidence / (basename+".json")
        spec.write_text(json.dumps(data,indent=2)+"\n")
        # Checked negative exit, not a test failure accidentally swallowed.
        return make(basename,"tests/breakwater_r74_h03_ride_gate.gd",(str(spec),),1,
                    lambda output: native_h03_valid(output,n,expected))

    import_log, code, errors = proc("import",[ *engine,"--editor","--import","--quit"])
    stats.append({"gate":"import","native_exit":code,"expected_exit":0,"engine_errors":errors,
                  "pass":code==0 and errors==0,"note":None})
    if not stats[-1]["pass"]:
        (evidence/"summary.json").write_text(json.dumps(stats,indent=2)+"\n")
        return 1
    gates = [
        make("W6","examples/breakwater_r74/w6_native/closed_gate.gd",("--combined",SCENE)),
        make("E01_control","tests/breakwater_r74_expanded_ride_probe.gd",("--extended",)),
        make("E01_whole","tests/breakwater_r74_expanded_ride_probe.gd",("--extended",SCENE)),
        make("LU02","tests/breakwater_r74_lu02_native_gate.gd",(SCENE,)),
        make("Y04_fitout","tests/breakwater_r74_y04_fitout_gate.gd",(SCENE,)),
        make("Y04_scaffold","tests/breakwater_r74_y04_scaffold_gate.gd",(SCENE,)),
        make("Y04_paint","tests/breakwater_r74_y04_work_markings_gate.gd",(SCENE,)),
        make("H03_geometry","tests/breakwater_r74_h03_bowl_geometry_gate.gd",
             (SCENE,PREFIX+"BreakwaterR74FreightDistrictQA.tscn")),
        make("H03_perimeter","tests/breakwater_r74_h03_perimeter_gate.gd",(SCENE,)),
        make("H03_finish","tests/breakwater_r74_h03_finish_gate.gd",(SCENE,)),
        make("lighting","tests/breakwater_r74_whole_lighting_gate.gd"),
        run_h03_case("h03_ride_cases",16,8),
        run_h03_case("h03_internal_recovery_cases",4,0),
    ]
    results = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        for label,result,desc in pool.map(lambda call:call(),gates):
            print(f"{label}: {'PASS' if desc['pass'] else 'FAIL'}",flush=True)
            stats.append(desc)
            results[label] = result
    try:
        old = report(results["E01_control"],"EXPANDED_E01_RIDE ")
        whole = report(results["E01_whole"],"EXPANDED_E01_RIDE ")
        same = old == whole and len(whole["runs"]) == 16 and whole["failures"] == 0
    except (ValueError,KeyError,TypeError):
        same = False
    stats.append({"gate":"E01_comparison","pass":same})
    (evidence/"summary.json").write_text(json.dumps(stats,indent=2)+"\n")
    return 0 if all(row["pass"] for row in stats) else 1


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project",type=Path)
    parser.add_argument("evidence",type=Path)
    raise SystemExit(run(parser.parse_args()))
