"""Record the actual three-way bounded J19 Godot tests, not release approval."""
import hashlib
import json
from pathlib import Path
import sys

from j17_preflight import get
from next_road_spans import geometry, line


def generate(log):
    prefix="J19_ALL_ARM_GATE "
    raw,=[json.loads(line[len(prefix):]) for line in Path(log).read_text().splitlines() if line.startswith(prefix)]
    assert raw["failure_count"]==0 and len(raw["retained_outer_caps"])==3
    assert all(q["stop_rays_passed"]==10 for q in raw["retained_outer_caps"].values())
    assert set(raw["seams"])=={"east","north","south"}
    assert all(q["single_support_columns"]==q["native_hits"]==169 for q in raw["seams"].values())
    digest=hashlib.sha256(Path("examples/breakwater_r74/j19_three_arm/j19-three-arm-surface.json").read_bytes()).hexdigest()
    reg=get("R7_2_Traffic_and_Detail_Register.json")
    p=next(q["stations_m_x_z_y"] for q in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if q["id"]=="E03")
    kept=geometry(p,89.5,124.5,6.11,6.11,.05)
    reserves={q["id"]:round(kept.Distance(line(q["ends"][0]).Buffer(6,24)),6) for q in reg["physical_crossing_candidates"] if q["id"] in {"PC05","PC33"}}
    assert min(reserves.values())>=.4
    raw["retained_E03_Mid_to_crossing_6m_buffers_m"]=reserves
    raw["surface_sha256"]=digest
    raw["carry_forward_E03_Mid_hard_m"]=33.75
    raw["incremental_pad_hard_asphalt_area_m2"]=9.1
    raw["status"]="HELD_THREE_ARM_J19_ENGINEERING_PREVIEW_ONLY"
    return json.dumps(raw,indent=2,sort_keys=True)+"\n"

if __name__=="__main__":
    print(generate(sys.argv[1]),end="")
