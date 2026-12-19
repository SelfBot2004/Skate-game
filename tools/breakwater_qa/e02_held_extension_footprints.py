"""Screen E02's emitted closed extension, including caps, against mapped reserves."""
import argparse
import json
from pathlib import Path

from east_link_reservations import e02, get


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native", type=Path)
    args = parser.parse_args()
    report = e02(get("R7_2_Traffic_and_Detail_Register.json"), args.native)
    report.update({"hard_span_s_m": [52, 146.75], "added_s_m": [145, 146.75],
                   "added_road_m": 1.75, "closed": True})
    print(json.dumps(report, indent=2))
    return int(not report["passes"])


if __name__ == "__main__":
    raise SystemExit(main())
