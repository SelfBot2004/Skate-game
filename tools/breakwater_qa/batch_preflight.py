#!/usr/bin/env python3
"""Fast opt-in handoff gate; never replaces mounted geometry or rider checks."""
import argparse
import re
import subprocess
import sys
import time
from pathlib import Path, PurePosixPath

ALLOWED = ("examples/breakwater_r74/", "docs/breakwater-docks/qa/",
           "tests/", "tools/breakwater_qa/")
ALLOWED_FILE = {"BREAKWATER_HANDOFF.md"}
SIDECARS = (".uid", ".import", ".tmp", ".pyc", ".bak")
EVIDENCE_ROOTS = ("docs/breakwater-docks", "examples/breakwater_r74", "tools/breakwater_qa")
EVIDENCE_SUFFIXES = {".json", ".py"}
SCENE_RESOURCES = re.compile(r'\bpath="res://([^"]+)"')
SCRIPT_RESOURCES = re.compile(r"""\bpreload\s*\(\s*['"]res://([^'"]+)['"]\s*\)""")
ROAD_CHECKS = [
    ("road ledger", ("tools/breakwater_qa/road_link_pass_progress.py","--verify")),
    ("footway ledger", ("tools/breakwater_qa/footway_pass_summary.py",)),
    ("public queue", ("tools/breakwater_qa/road_path_workflow.py","--verify")),
]

def run(args):
    return subprocess.run(args,text=True,capture_output=True,check=True)

def git(*args):
    return run(["git",*args]).stdout

def allowed(name):
    return (name in ALLOWED_FILE or name.startswith(ALLOWED)) and not (
        name.endswith(SIDECARS) or any(x.startswith(".") for x in PurePosixPath(name).parts)
    )

def resource_issues(path, content, indexed, modified=()):
    suffix = PurePosixPath(path).suffix
    if suffix in {".tscn", ".tres"}:
        dependencies = set(SCENE_RESOURCES.findall(content))
    elif suffix == ".gd":
        # Preloads are needed at parse time. Do not treat dynamic load() calls
        # (which can intentionally reference optional assets) as hard dependencies.
        lines = (line for line in content.splitlines()
                 if not line.lstrip().startswith("#"))
        dependencies = set(SCRIPT_RESOURCES.findall("\n".join(lines)))
    else:
        return []
    return [
        f"{path}: {reason}: res://{name}"
        for name in sorted(dependencies)
        for reason in (["not in Git index"] if name not in indexed
                       else ["working copy differs from screened dependency"]
                       if name in modified else [])
    ]


def scene_issues(scene, content, indexed):
    return resource_issues(scene, content, indexed)

def evidence_issues(present, indexed, modified):
    """Ensure the live ledger inputs match the audited revision."""
    problems=[]
    for name in sorted(present):
        if name not in indexed:
            problems.append(f"untracked ledger input (not in screened revision): {name}")
    for name in sorted(modified):
        if name.endswith(tuple(EVIDENCE_SUFFIXES)) and any(
            name.startswith(root + "/") for root in EVIDENCE_ROOTS
        ):
            problems.append(f"ledger input differs from screened revision: {name}")
    return problems



def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--check-head",action="store_true",
                   help="compare the most recent commit against its first parent (default: stage)")
    a=p.parse_args()
    start=time.monotonic()
    if git("rev-parse","--show-prefix").strip():
        p.error("Run from the repository root.")
    base=["HEAD^","HEAD"] if a.check_head else ["--cached"]
    changes=git("diff",*base,"--name-status","--no-renames","-z").rstrip("\0").split("\0")
    if len(changes)%2: raise SystemExit("Malformed test-batch Git status.")
    entries=list(zip(changes[::2],changes[1::2]))
    if not entries:
        raise SystemExit("No changed handoff files to screen.")
    problems=[]
    indexed=set(git("ls-tree","-r","--name-only","-z","HEAD").split("\0")) if a.check_head else set(
        git("ls-files","-z","--cached").split("\0"))
    selector="HEAD:" if a.check_head else ":"
    workbase=["HEAD"] if a.check_head else []
    modified=set(git("diff",*workbase,"--name-only","-z").split("\0"))
    for status,name in entries:
        if not allowed(name): problems.append(f"outside opt-in handoff scope: {name}")
        if status not in {"A","M"}: problems.append(f"unsupported change {status}: {name}")
        if name in modified: problems.append(f"working copy differs from screened revision: {name}")
        if status in {"A","M"} and name.endswith((".tscn",".tres",".gd")):
            problems.extend(resource_issues(name,git("show",selector+name),indexed,modified))
    # Ledger verifiers read dependency files from the working directory.
    # Permit generated editor/cache sidecars, not alternate Python/JSON inputs.
    present={p.as_posix() for root in EVIDENCE_ROOTS for p in Path(root).rglob("*")
             if p.suffix in EVIDENCE_SUFFIXES and p.is_file()}
    problems.extend(evidence_issues(present,indexed,modified))
    if problems:
        raise SystemExit("\n".join(problems))
    for label,argv in ROAD_CHECKS:
        try:
            run([sys.executable,*argv])
        except subprocess.CalledProcessError as error:
            raise SystemExit(f"{label} failed:\n{error.stdout}{error.stderr}") from None
    print(f"PASS: {len(entries)} handoff paths, indexed Godot dependencies and 3 ledgers in "
          f"{time.monotonic()-start:.2f}s (source preflight only; no native/rider approval).")

if __name__=="__main__":
    main()
