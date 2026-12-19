"""Frame actual east N02 and inherited P75 meshes; omit shader-only paint."""
import json
from pathlib import Path
import sys

out=Path(sys.argv[1])
source=out/"actual_east.ndjson"
shots=[
 {"name":"n02-east-plan","eye":[-29,155,141],"width":150,"resolution":[1500,670]},
 {"name":"n02-east-detail","eye":[-34,19.5,162],"look":[-4.5,.25,141.0],"width":65,"resolution":[1500,800]},
]
(out/"east-cameras.json").write_text(json.dumps(shots,indent=2))
clean=[]
for line in source.read_text().splitlines():
    row=json.loads(line)
    path=row["path"]
    if path.startswith("R74Terrain/"):
        low=path.lower()
        row.pop("base_image",None)
        row.pop("uv",None)
        if low.endswith("/macroformation"): row["rgba"]="778178"
        elif "carriageway" in low: row["rgba"]="4a5658"
        elif "kerb" in low: row["rgba"]="a3a098"
        elif "footway" in low or "rearwalk" in low: row["rgba"]="b0ada1"
        elif "feather" in low: row["rgba"]="819590"
        elif "p75courtpavement" in low: row["rgba"]="7c8581"
    clean.append(json.dumps(row,separators=(",",":")))
(out/"east-offline.ndjson").write_text("\n".join(clean)+"\n")
