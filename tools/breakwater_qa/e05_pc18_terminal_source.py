"""Quantify terminal overlap from exact source faces; never intend a second floor."""
import json
from pathlib import Path
from e03_west_footprint import union
from next_road_spans import geometry, get

def audit():
    source=json.loads(Path("docs/breakwater-docks/qa/e05-pc18-terminal-source.json").read_text())
    old=union([[(p[0],p[2]) for p in f] for f in source["old_upper_fade_faces"]])
    terrain=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    road=next(r["stations_m_x_z_y"] for r in terrain["road_profiles"] if r["id"]=="E05")
    hard=geometry(road,31.,32.25,5.46,5.46,.025)
    assert old.IsValid() and hard.IsValid()
    return dict(old_fade_area_m2=old.GetArea(),new_hard_overlap_with_old_fade_m2=hard.Intersection(old).GetArea(),
                old_fade_triangle_count=len(source["old_upper_fade_faces"]),
                original_s31_pins=len(source["exact_s31_seam"]),
                max_abs_hard_minus_fade_mm=source["max_abs_sample_hard_minus_fade_mm"])
if __name__=="__main__":
    print(json.dumps(audit(),indent=2,sort_keys=True))
