"""Extend the existing held J25 pad inward without mounting two collision owners."""
import argparse
import json
from pathlib import Path
import j25_pad_export as model
from next_road_spans import polygon

NEW=Path("examples/breakwater_r74/j25_inbound/j25-inbound-surface.json")
PROOF=Path("docs/breakwater-docks/qa/j25-inbound-plan.json")
OLD_PLAN=model.REPORT
OLD_SURFACE=model.SURFACE

def run():
    old=json.loads(OLD_PLAN.read_text())
    old_mesh=json.loads(OLD_SURFACE.read_text())
    model.Z0=201.75
    try:
        mesh,p=model.export()
    finally:
        model.Z0=204.
    assert abs(p["hard_s_m"]["R401"][1]-old["hard_s_m"]["R401"][1])<1e-8
    assert p["hard_s_m"]["R405"]==old["hard_s_m"]["R405"]
    assert p["terminals"][1]==old["terminals"][1]
    assert p["terminals"][0]["z"] < old["terminals"][0]["z"]
    old_f,new_f=map(lambda m:polygon(m["formation_xz"]),(old_mesh,mesh))
    from next_road_spans import rect
    interior=rect((-409,205.26,-368,236))
    assert old_f.Intersection(interior).SymDifference(new_f.Intersection(interior)).GetArea()<1e-5
    for region in mesh["regions"]:
        def far(m):
            points=m["regions"][region]
            return {tuple(tuple(x) for x in points[i:i+3]) for i in range(0,len(points),3) if min(x[2] for x in points[i:i+3])>=205.78}
        assert far(mesh)==far(old_mesh),region
    p["state"]="HELD_J25_PAD_INBOUND_EXTENSION_NO_SWEEP_RELEASE"
    p["R401_new_hard_m"]=round(old["hard_s_m"]["R401"][0]-p["hard_s_m"]["R401"][0],6)
    p["R405_new_hard_m"]=0.0
    p["added_road_hard_area_m2"]=round(p["region_projected_m2"]["Carriageway"]-old["region_projected_m2"]["Carriageway"],6)
    p["old_inbound_shell_replaced"]=old["terminals"][0]
    p["unchanged_region_triangles_from_world_z"]=205.78
    return mesh,p

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify",action="store_true")
    args=parser.parse_args()
    m,p=run()
    for path,v in [(NEW,json.dumps(m,separators=(",",":"))+"\n"),(PROOF,json.dumps(p,indent=2)+"\n")]:
        if args.verify:
            assert path.read_text()==v,str(path)
        else:path.write_text(v)
    print(json.dumps(p))
