"""Verify the W3-10 exact native concrete/closure polygons against the plan."""
import argparse
import json
from pathlib import Path

from w6_b21_footprint import load, screen

SPANS = {"W310WorkshopSide", "W310TransitShedWest", "W310TransitShedEast"}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("witness", type=Path)
    a = p.parse_args()
    report = screen(load(a.witness), "W3-10", SPANS)
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report["passes"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
