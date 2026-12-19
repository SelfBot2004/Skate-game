"""Archive the Godot pad-to-E06 native seam and closed terminal proofs."""
import hashlib
import json
from pathlib import Path
import sys

def main():
    tag="J20_WORKSHOP_GATE "
    report,=[json.loads(l[len(tag):]) for l in Path(sys.argv[1]).read_text().splitlines() if l.startswith(tag)]
    sha=hashlib.sha256(Path("examples/breakwater_r74/j20_preview/j20-surface.json").read_bytes()).hexdigest()
    assert report["asset_sha256"]==sha and report["failure_count"]==0
    assert report["seams"]["east"]["native_hits"]==report["seams"]["east"]["single_support_columns"]==169
    assert report["retained_outer_caps"]["E06WorkshopHolds"]["stop_rays_passed"]==10
    assert sum(v["stop_rays_passed"] for v in report["retained_outer_caps"].values())==22
    report["existing_E06_hard_stage_reused_m"]=26.75
    report["status"]="NATIVE_J20_E06_JOIN_OPT_IN_BOTH_E03_ENDS_CAPPED_NO_RIDE_CLAIM"
    print(json.dumps(report,sort_keys=True,indent=2))

if __name__=="__main__":
    main()
