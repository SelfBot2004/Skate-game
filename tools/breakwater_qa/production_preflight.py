#!/usr/bin/env python3
"""Read-only Breakwater preflight and progress report. Standard library only."""
import argparse
import importlib.util
import json
import shutil
from pathlib import Path

def report(root):
    qa = root / "docs/breakwater-docks/qa"
    def load(name):
        p = qa / name
        return json.loads(p.read_text(encoding="utf-8")) if p.is_file() else {}
    road = load("road-link-pass-progress.json")
    workflow = load("road-path-workflow-status.json")
    assets = load("asset-plan-coverage.json")
    built = road.get("tested_closed_preview_total_m")
    remaining = road.get("still_unbuilt_m")
    junctions = workflow.get("junctions", {})
    return {
        "scope": "Committed evidence only; not runtime or device verification",
        "tools": {name: shutil.which(name) for name in
                  ("godot", "godot4", "blender", "gltfpack", "gdalinfo", "adb", "renderdoccmd")},
        "python_modules": {name: importlib.util.find_spec(name) is not None for name in
                           ("numpy", "shapely", "networkx", "trimesh", "osgeo", "pytest")},
        "roads": {"tested_closed_m": built, "unbuilt_m": remaining,
                  "coverage_percent": round(100*built/(built+remaining), 2)
                  if built is not None and remaining is not None and built+remaining > 0 else None,
                  "held_unbuilt_m": road.get("still_unbuilt_inside_registered_holds_m")},
        "junctions": {"planned": junctions.get("count"),
                      "closed_preview": junctions.get("closed_preview_evidence_count"),
                      "ordinary_access_held": sum(x.get("ordinary_access") == "held" for x in junctions.get("by_site", []))},
        "assets": {"planned": assets.get("planned_count"), "coverage": assets.get("coverage_counts")},
        "qa_scripts": sorted(p.name for p in (root/"tools/breakwater_qa").glob("test_*.py")),
        "missing_ledgers": [n for n in ("road-link-pass-progress.json","road-path-workflow-status.json","asset-plan-coverage.json") if not (qa/n).is_file()]
    }

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    args = parser.parse_args()
    print(json.dumps(report(args.root), indent=2))

if __name__ == "__main__":
    main()
