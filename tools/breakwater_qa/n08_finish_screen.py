"""Check conservative widened shader shapes fit the unchanged hard asphalt."""
import json
import re
from pathlib import Path

base=Path("examples/breakwater_r74")
spec=json.loads((base/"n08_west_shift/crossing_approaches.json").read_text())["spans"][0]
src=(base/"n08_finish/n08_road_finish.gd").read_text()
profiles=[]
for s,u,hs,hu in re.findall(r"Vector4\((-?[.0-9]+),(-?[.0-9]+),(-?[.0-9]+),(-?[.0-9]+)\)",src):
    s,u,hs,hu=map(float,(s,u,hs,hu))
    long=abs(hs)+.12
    trans=hu+abs(hs)*.17+.14
    cap=min(s-long-spec["start_m"],spec["end_m"]-s-long)
    edge=3.5-abs(u)-trans
    assert cap>2.5 and edge>0., (s,cap,edge)
    profiles.append(dict(station=s,offset=u,hard_end_clearance_m=round(cap,6),asphalt_edge_clearance_m=round(edge,6)))
assert len(profiles)==5 and spec["id"]=="N08WestShiftApproach"
print(json.dumps(dict(scope="Shader UV2 footprints only; no physically opened or added road",native_span=spec,profiles=profiles),indent=2))
