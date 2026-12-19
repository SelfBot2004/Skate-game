"""Prepare exact E02 scene meshes for representative offline material rendering."""
import json
from pathlib import Path
import sys

out=Path(sys.argv[1])
shots=[
 {"name":"e02-plan","eye":[52,154,59],"width":107,"resolution":[1200,1100]},
 {"name":"e02-bend","eye":[81,25,20],"look":[51.5,.25,55.5],"width":80,"resolution":[1200,790]},
]
(out/"e02-cameras.json").write_text(json.dumps(shots,indent=2))
clean=[]
for line in (out/"actual_e02.ndjson").read_text().splitlines():
    row=json.loads(line)
    p=row["path"]
    if p.startswith("R74Terrain/"):
        lo=p.lower()
        row.pop("base_image",None)
        row.pop("uv",None)
        if lo.endswith("/macroformation"): row["rgba"]="79857d"
        elif "e02" in lo:
            if "carriageway" in lo: row["rgba"]="485456"
            elif "kerb" in lo: row["rgba"]="b0aaa2"
            elif "footway" in lo: row["rgba"]="a6a99d"
            elif "feather" in lo: row["rgba"]="829490"
    clean.append(json.dumps(row,separators=(",",":")))
(out/"e02-offline.ndjson").write_text("\n".join(clean)+"\n")
