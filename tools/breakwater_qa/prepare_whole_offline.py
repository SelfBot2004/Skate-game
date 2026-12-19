"""Representative matte materials for native geospatial surfaces, visual only."""
import json
from pathlib import Path
import sys

source,dest=(Path(x) for x in sys.argv[1:])
with source.open() as src,dest.open("w") as target:
    for line in src:
        r=json.loads(line)
        path=r["path"]
        if path.startswith("R74Terrain/"):
            r.pop("base_image",None)
            r.pop("uv",None)
        if path.split("/")[-1]=="H03Bowl":
            r["rgba"]="aea18e"
        if path.startswith("Y04WorkMarkings/"):
            r["rgba"]="c5a55b"
        target.write(json.dumps(r,separators=(",",":"))+"\n")
