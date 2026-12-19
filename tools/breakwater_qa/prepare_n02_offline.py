"""Derive review cameras/annotation anchors from actual Godot mesh vertices."""
from pathlib import Path
from collections import defaultdict
from statistics import mean
import json
import math
import sys

source, output = (Path(x) for x in sys.argv[1:])
result = output / "approx.ndjson"
rows=defaultdict(list)
colors={
 "N02Carriageway":"595957", "N02LeftKerb":"aaa9a1", "N02RightKerb":"aaa9a1",
 "N02LeftFootway":"9d9993","N02RightFootway":"9d9993",
 "N02LeftFeather":"8a9288","N02RightFeather":"8a9288","N02TieInCaps":"828a85",
}
with result.open("w") as target:
    for line in source.open():
        m=json.loads(line)
        name=m["path"].split("/")[-1]
        if name in colors:
            m["rgba"]=colors[name]
            m.pop("uv",None)
            m.pop("base_image",None)
            rows[name]+=m["v"]
        if "/N02EndStop/" in m["path"]:
            rows["barrier"]+=m["v"]
        target.write(json.dumps(m,separators=(",",":"))+"\n")
if not rows["N02Carriageway"] or not rows["N02LeftKerb"]:
    raise SystemExit("Road/kerb mesh absent; not exporting an invented N02 view.")
road=rows["N02Carriageway"]
usable=[p for key in colors for p in rows[key]]+rows["barrier"]
lo,hi=[list(f(axis) for axis in zip(*usable)) for f in (min,max)]
center=[(a+b)*.5 for a,b in zip(lo,hi)]
def center_of(pts):
    return [mean(q) for q in zip(*pts)]
kerb=center_of(rows["N02LeftKerb"])
road_center=center_of(road)
nearest=sorted(rows["N02LeftKerb"],key=lambda p:sum((a-b)**2 for a,b in zip(p,kerb)))[0]
dist=[a-b for a,b in zip(road_center,kerb)]
angle=math.atan2(dist[2],dist[0])
camera_specs=[
    {"name":"n02-plan","eye":[center[0],max(hi[1]+65,80),center[2]],"width":max(hi[0]-lo[0]+19,(hi[2]-lo[2]+19)*1420/830),"resolution":[1420,830]},
    {"name":"n02-kerb","eye":[nearest[0]-math.cos(angle)*7+math.sin(angle)*8,nearest[1]+6.2,nearest[2]-math.sin(angle)*7-math.cos(angle)*8],
      "look":[nearest[0]+math.cos(angle)*1.6,nearest[1],nearest[2]+math.sin(angle)*1.6],"width":24,"resolution":[1420,640]}
]
(output/"n02-cameras.json").write_text(json.dumps(camera_specs,indent=2))
anchors={"road":road_center,"kerb":nearest,"bounds":[lo,hi]}
if rows["N02LeftFootway"]:
    anchors["footway"]=center_of(rows["N02LeftFootway"])
if rows["barrier"]:
    anchors["barrier"]=center_of(rows["barrier"])
(output/"n02-anchors.json").write_text(json.dumps(anchors,indent=2))
print(json.dumps({"scene_notes":"Anchors derived from final visual geometry","road_vertices":len(road),"kerb_vertices":len(rows["N02LeftKerb"]),"bounds":[lo,hi]}))
