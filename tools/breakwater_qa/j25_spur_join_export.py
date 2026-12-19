"""Combined held J25 and R401 spur. A shared merge, not two overlapping owners."""
import argparse
import json
import math
from pathlib import Path
import j25_pad_export as source
from next_road_spans import polygon, rect
from j19_surface_export import ring_sets, ears, area

DST=Path("examples/breakwater_r74/j25_spur_join/j25-spur-surface.json")
PROOF=Path("docs/breakwater-docks/qa/j25-spur-join-plan.json")

def build():
    old=json.loads(Path("docs/breakwater-docks/qa/j25-inbound-plan.json").read_text())
    source.Z0,source.Z1=201.75,248.331
    mesh, p=source.export(join_spur=True)
    assert p["hard_s_m"]["R405"]==old["hard_s_m"]["R405"]
    assert p["hard_s_m"]["R401"][0]==old["hard_s_m"]["R401"][0]
    assert abs(p["hard_s_m"]["R401"][1]-366.25)<.0001
    assert p["terminals"][0]==old["terminals"][0]
    p["status"]="CLOSED_J25_SPUR_SHARED_FORMATION_PC45_PC46_HELD"
    p["R401_new_hard_s_m"]=[old["hard_s_m"]["R401"][1],360.]
    p["R401_new_hard_m"]=round(360.-old["hard_s_m"]["R401"][1],6)
    p["R405_new_hard_m"]=0.
    # Clip only inside small bounded blocks. A single skinny triangulation
    # of the whole outline creates broadphase boxes spanning the entire pad.
    footprint=polygon(mesh["formation_xz"])
    x0,x1,z0,z1=footprint.GetEnvelope()
    block=2.
    micro=[]
    for x in range(math.floor(x0/block),math.ceil(x1/block)):
        for z in range(math.floor(z0/block),math.ceil(z1/block)):
            for ring in ring_sets(footprint.Intersection(rect((x*block,z*block,(x+1)*block,(z+1)*block)))):
                micro.extend([[[round(a,8),round(b,8)] for a,b in t] for t in ears(ring) if area(list(t))>1e-8])
    assert abs(sum(abs(area(t)) for t in micro)-footprint.GetArea())<.002
    mesh["cut_tiles_xz"]=micro
    p["cut_tiles"]=len(micro)
    return mesh,p
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    d,proof=build()
    for path,s in ((DST,json.dumps(d,separators=(",",":"))+"\n"),(PROOF,json.dumps(proof,indent=2)+"\n")):
        if a.verify: assert path.read_text()==s,path
        else:path.write_text(s)
    print(json.dumps(proof))
