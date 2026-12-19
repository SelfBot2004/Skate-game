"""Representative offline finish for real N03 pavement and hold meshes."""
import json
from pathlib import Path
import sys

o=Path(sys.argv[1])
views=[
 {"name":"n03-context","eye":[-159.,450.,244.],"width":418,"resolution":[1740,940]},
 {"name":"n03-bend","eye":[-278.,37.7,279.],"look":[-260.,.8,322.],"width":90,"resolution":[1740,850]},
]
(o/"n03-cameras.json").write_text(json.dumps(views,indent=2))
contours=[]
for line in (o/"actual_n03.ndjson").read_text().splitlines():
    r=json.loads(line)
    p=r["path"]
    if p.startswith("R74Terrain/"):
        low=p.lower()
        r.pop("base_image",None)
        r.pop("uv",None)
        if low.endswith("/macroformation"): r["rgba"]="737e73"
        elif "n03arm" in low and "carriageway" in low: r["rgba"]="485355"
        elif "carriageway" in low: r["rgba"]="5d6a6b"
        elif "kerb" in low: r["rgba"]="afaaa0"
        elif "footway" in low or "rearwalk" in low: r["rgba"]="a4a79b"
        elif "feather" in low: r["rgba"]="83968b"
        elif "p75courtpavement" in low: r["rgba"]="858e88"
    contours.append(json.dumps(r,separators=(",",":")))
(o/"n03-offline.ndjson").write_text("\n".join(contours)+"\n")
