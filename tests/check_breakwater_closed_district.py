#!/usr/bin/env python3
"""Rebuild the Godot import cache and run the private district's regression gates."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

BASE_SCENE = "res://examples/breakwater_r74/BreakwaterR74ClosedSectorsQA.tscn"
BAD_ENGINE = re.compile(r"(?m)^(?:SCRIPT ERROR|ERROR):")
CORE_GATES = {
    "closed_sectors_gate": (),
    "closed_sectors_asset_equality": (),
    "closed_scene_inventory_gate": (),
    "district_review_gate": (),
    "k316_north_geometry_gate": (),
    "k316_rolling_control_gate": (),
    "rolling_contact_negative_gate": (),
    "y04_fitout_gate": (BASE_SCENE,),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--candidate", help="Also check the workshop in this derived res:// scene")
    args = parser.parse_args()
    project, evidence = args.project.resolve(), args.evidence.resolve()
    if not (project / "project.godot").is_file():
        parser.error("The supplied project has no project.godot")
    if evidence.exists() and (not evidence.is_dir() or any(evidence.iterdir())):
        parser.error("Use a new or empty evidence directory; evidence is not overwritten")
    godot = shutil.which("godot")
    if not godot:
        parser.error("Godot is not on PATH")
    evidence.mkdir(parents=True, exist_ok=True)
    common = [godot, "--headless", "--path", str(project)]
    status = []

    def run(name, command, env, seconds=240):
        try:
            proc = subprocess.run(command, cwd=project, env=env, timeout=seconds,
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=False)
            data, code = proc.stdout, proc.returncode
        except subprocess.TimeoutExpired as exc:
            data, code = (exc.stdout or b"") + b"\nGate timed out\n", 124
        log = evidence / f"{name}.log"
        log.write_bytes(data)
        output = data.decode("utf-8", errors="replace")
        # Godot can print script/engine errors while returning a success status.
        engine_errors = len(BAD_ENGINE.findall(output))
        status.append({"gate": name, "exit": code, "engine_errors": engine_errors,
                       "pass": code == 0 and engine_errors == 0, "log": log.name})
        print(f"{name}: {'PASS' if status[-1]['pass'] else 'FAIL'}", flush=True)
        return status[-1]["pass"]

    with tempfile.TemporaryDirectory(prefix="r74-closed-check-") as tmp:
        env = os.environ.copy()
        for key in ("XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME"):
            folder = Path(tmp) / key
            folder.mkdir()
            env[key] = str(folder)
        if run("godot_import", [*common, "--editor", "--import", "--quit"], env):
            native = [*common, "--disable-render-loop", "--fixed-fps", "60", "--script"]
            for gate, user_args in CORE_GATES.items():
                run(gate, [*native, f"tests/breakwater_r74_{gate}.gd", "--", *user_args], env)
            run("native_ride_ab", [sys.executable, "tests/compare_breakwater_closed_sectors_rides.py",
                                  str(project), str(evidence / "native-ride-ab")], env, 750)
            ride_logs = evidence / "native-ride-ab"
            unexpected = sum(len(BAD_ENGINE.findall(log.read_text(errors="replace")))
                             for log in ride_logs.glob("*.log"))
            if unexpected:
                status[-1].update(engine_errors=unexpected, **{"pass": False})
            if args.candidate:
                run("candidate_workshop", [*native, "tests/breakwater_r74_y04_fitout_gate.gd",
                                          "--", args.candidate], env)

    (evidence / "summary.json").write_text(json.dumps(status, indent=2) + "\n")
    return 0 if all(row["pass"] for row in status) else 1


if __name__ == "__main__":
    raise SystemExit(main())
