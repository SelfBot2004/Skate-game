"""Read exact Godot triangles, approximate shader-only colors, and frame P75."""
import json
from pathlib import Path
import sys

o=Path(sys.argv[1])
views=[
 {"name":"p75_top","eye":[-59.5,125,142],"width":74,"resolution":[1440,840]},
 {"name":"p75_court","eye":[-41.5,23.4,166.3],"look":[-57.4,0.35,133.9],"width":31.6,"resolution":[1440,840]},
]
(o/"p75-cameras.json").write_text(json.dumps(views,indent=2))
lines=[]
for line in (o/"p75-native.ndjson").read_text().splitlines():
    r=json.loads(line)
    p=r["path"]
    if p.startswith("R74Terrain/"):
        r.pop("base_image",None)
        r.pop("uv",None)
        low=p.lower()
        if low.endswith("/macroformation"): r["rgba"]="777f74"
        if "carriageway" in low: r["rgba"]="4d5556"
        if any(k in low for k in ("kerb","curb")): r["rgba"]="a8a7a0"
        if ("p75" in low or "staff" in low) and ("rear" in low or "footway" in low): r["rgba"]="a8a497"
        if ("p75court" in low or "p75staffcourt" in low) and "hold" not in low: r["rgba"]="747875"
        if any(k in low for k in ("paint","bayline","markings")): r["rgba"]="bac0b2"
    lines.append(json.dumps(r,separators=(",",":")))
(o/"p75-review.ndjson").write_text("\n".join(lines)+"\n")
