"""Capture actual built N04 road sections and inherited district context."""
import json
from pathlib import Path
import sys

o=Path(sys.argv[1])
views=[
 {"name":"n04-plan","eye":[-70.,360.,232.],"width":172,"resolution":[1480,1680]},
 {"name":"n04-basin-context","eye":[-126.,48.,204.],"look":[-88.,.7,229.],"width":112,"resolution":[1480,810]},
]
(o/"n04-cameras.json").write_text(json.dumps(views,indent=2))
rows=[]
for line in (o/"actual_n04.ndjson").read_text().splitlines():
    r=json.loads(line)
    p=r["path"]
    if p.startswith("R74Terrain/"):
        low=p.lower()
        r.pop("base_image",None)
        r.pop("uv",None)
        if low.endswith("/macroformation"): r["rgba"]="737f75"
        elif "n04arm" in low and "carriageway" in low: r["rgba"]="475658"
        elif "carriageway" in low: r["rgba"]="5d696b"
        elif "kerb" in low: r["rgba"]="aaa69d"
        elif "footway" in low or "rearwalk" in low: r["rgba"]="a1a49b"
        elif "feather" in low: r["rgba"]="829589"
    rows.append(json.dumps(r,separators=(",",":")))
(o/"n04-offline.ndjson").write_text("\n".join(rows)+"\n")
