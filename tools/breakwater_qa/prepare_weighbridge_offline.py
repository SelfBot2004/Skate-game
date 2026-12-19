"""Frame the Godot B10/Y08 geometry; only offline terrain material is approximated."""
import json
from pathlib import Path
import sys

out = Path(sys.argv[1])
cameras = [
    {"name": "weigh_plan", "eye": [-181, 125, 152], "width": 63, "resolution": [1500, 780]},
    {"name": "weigh_approach", "eye": [-143, 28, 134], "look": [-181, 2, 156], "width": 61, "resolution": [1500, 780]},
]
(out / "weigh_cameras.json").write_text(json.dumps(cameras, indent=2))
clean = []
for line in (out / "actual.ndjson").read_text().splitlines():
    row = json.loads(line)
    name = row["path"]
    if name.startswith("R74Terrain/"):
        row.pop("base_image", None)
        row.pop("uv", None)
        if name == "R74Terrain/MacroFormation":
            row["rgba"] = "7f8278"
        elif name.endswith("N02Carriageway"):
            row["rgba"] = "505859"
        elif any(key in name for key in ("N02LeftKerb", "N02RightKerb", "TieInCaps")):
            row["rgba"] = "b6b9ae"
        elif name.endswith("Y08WeighHardstand"):
            row["rgba"] = "92918d"
        elif name.endswith("Y08WeighDeck"):
            row["rgba"] = "596161"
    if name.startswith("R71Architecture/B10/") and name.split("/")[2] in {"north","south","east","west"} and row["rgba"] == "848f89":
        # Recognize shader-only office wall panels, not the door, roof or trims.
        row["rgba"] = "815047"
    clean.append(json.dumps(row, separators=(",", ":")))
(out / "weigh_approx.ndjson").write_text("\n".join(clean) + "\n")
