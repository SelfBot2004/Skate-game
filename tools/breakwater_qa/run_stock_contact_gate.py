#!/usr/bin/env python3
"""Fail-closed fixed-60 stock contact and release checks (not route approval)."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

BASE = "e315b94783a14d04ccb8212a6d315a1f8245b727"
ENGINE = "4.8.stable.official.6b1d9928d"
QA = Path("docs/breakwater-docks/qa")
RELEASE = "6e5b9f0aef1ee7b9e5d2206d647c405e49c8b86e56c4b86f021a5bf99e4b985b"
MOUNT = "cf9be2b93d101c3ae3ac811f760eba74781d1937167ae6ae9ae3d98af5e92714"
MODES = ("synthetic-release", "e06-contact", "e06-release")


def run_one(mode, root, env, binary, deadline, scratch):
    base = [binary, "--headless", "--disable-render-loop", "--fixed-fps", "60", "--path", str(root), "-s"]
    if mode == "synthetic-release":
        env = {**env, "E03_BLEND_RELEASE": "1"}
        cmd = base + ["res://tests/diagnostics/e03_stock_release_controls.gd"]
        mark, expected, rc = "E03_STOCK_RELEASE_CONTROLS ", RELEASE, 0
    elif mode == "e06-contact":
        cmd = base + ["tests/breakwater_r74_e02_native_ride.gd", "--",
                      "res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn",
                      "r401_central_center_at", "r401_central_right_at",
                      "E06WorkshopCarriageway/Collision", "r401_central_terminal_guard",
                      "9.75", "36.5", "2.75", "--unbraked-hold"]
        expected = json.loads((root / QA / "e06-native-request.json").read_text())["native_result_sha256"]
        mark, rc = "CLOSED_SURVEYED_NATIVE_RIDE ", 1
    else:
        s = (root / "tests/breakwater_r74_rolling_contact_negative_gate.gd").read_text()
        for old in ("origin,side,direction,true)", "await drop(ledge,true)"):
            if s.count(old) != 1:
                raise RuntimeError("stock-only transform no longer matches the historical harness")
            s = s.replace(old, old.replace("true)", "false)"))
        script = scratch / "stock_negative.gd"
        script.write_text(s)
        cmd = base + [str(script), "--", "--e06-workshop"]
        mark, expected, rc = "E06_NEGATIVE_CONTROLS ", MOUNT, 0
    proc = subprocess.run(cmd, cwd=root, env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, timeout=deadline, check=False)
    lines = proc.stdout.splitlines()
    matching = [line for line in lines if line.startswith(mark.encode())]
    errors = [line for line in lines if re.search(rb"(^|\x1b\[[0-9;]+m)(?:SCRIPT ERROR|ERROR):", line)]
    if proc.returncode != rc or len(matching) != 1 or errors:
        raise RuntimeError(f"{mode}: expected exit {rc} and one clean result; got {proc.returncode}; "
                           + (proc.stdout[:2000] + b"\n...\n" + proc.stdout[-1000:]).decode(errors="replace"))
    sha = hashlib.sha256(matching[0]).hexdigest()
    if sha != expected:
        raise RuntimeError(f"{mode}: baseline mismatch ({sha} != {expected})")
    return {"mode": mode, "engine_exit": rc, "record_sha256": sha}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode", choices=(*MODES, "all"))
    p.add_argument("--godot", default="godot")
    p.add_argument("--timeout", type=int, default=240)
    a = p.parse_args()
    root = Path(__file__).resolve().parents[2]
    env = {k: v for k, v in os.environ.items() if not k.startswith(("E03_", "E06_", "GODOT_"))}
    with tempfile.TemporaryDirectory(prefix="skatelab-contact-") as tmp:
        scratch = Path(tmp)
        for key in ("XDG_CACHE_HOME", "XDG_CONFIG_HOME", "XDG_DATA_HOME"):
            d = scratch / key
            d.mkdir()
            env[key] = str(d)
        def git(*args):
            return subprocess.run(("git", *args), cwd=root, capture_output=True, check=True).stdout
        if a.timeout <= 0:
            p.error("--timeout must be positive")
        try:
            git("cat-file", "-e", BASE + "^{commit}")
        except subprocess.CalledProcessError:
            p.error(f"baseline {BASE} is missing; fetch it before running")
        if git("diff", "--name-only", BASE, "--", ".", ":(exclude)tools/breakwater_qa/run_stock_contact_gate.py",
               ":(exclude)docs/breakwater-docks/qa/STOCK_CONTACT_GATE.md"):
            p.error("checkout differs from pinned baseline inputs")
        for name in ("override.cfg", ".godot/extension_list.cfg"):
            f = root / name
            if f.is_file() and f.read_bytes().strip():
                p.error(f"unexpected project override or native extension list: {name}")
        if not (root / ".godot/imported").is_dir():
            p.error("import baseline first with pinned Godot editor")
        try:
            got = subprocess.run([a.godot, "--version"], cwd=root, env=env, capture_output=True, check=True)
            if got.stdout.decode().strip() != ENGINE:
                p.error(f"required Godot build: {ENGINE}")
            modes = MODES if a.mode == "all" else (a.mode,)
            results = [run_one(m, root, env, a.godot, a.timeout, scratch) for m in modes]
        except (RuntimeError, OSError, subprocess.SubprocessError) as exc:
            p.exit(1, f"{exc}\n")
    print(json.dumps({"baseline": BASE, "engine": ENGINE, "fixed_hz": 60, "checks": results}))


if __name__ == "__main__":
    main()
