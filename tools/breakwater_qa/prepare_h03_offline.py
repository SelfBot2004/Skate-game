"""Apply offline-only material shorthand and report actual mesh low point."""
import json
from pathlib import Path
import sys

source, dest = (Path(x) for x in sys.argv[1:])
bowls=[]
with dest.open("w") as output:
    for line in source.open():
        row=json.loads(line)
        if row["path"].split("/")[-1]=="H03Bowl":
            row["rgba"]="aea18e"
            row.pop("base_image",None)
            row.pop("uv",None)
            bowls.extend(row["v"])
        output.write(json.dumps(row,separators=(",",":"))+"\n")
if not bowls:
    raise SystemExit("H03 named geometry not exported")
point=min(bowls,key=lambda p:p[1])
print(json.dumps({"min_y":point[1],"low_x":point[0],"low_z":point[2],"measured_vertices":len(bowls)}))
