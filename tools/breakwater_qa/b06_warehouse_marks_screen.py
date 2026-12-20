"""Audit native placement of visual-only B06 upper frontage plates."""
import json
import sys

from next_road_spans import ADVISORY, get, registered_buffers, site, rect, polygon, line


def audit(native):
    assert not native["errors"] and native["sign_count"]==7
    guards={}
    for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]:
        if r["layer"] in ADVISORY or r["id"]=="B06":
            continue
        p=site(r)
        if p is not None and not p.IsEmpty():
            guards[r["id"]]=p if p.IsValid() else p.MakeValid()
    for group in registered_buffers(get("R7_2_Traffic_and_Detail_Register.json")).values():
        guards.update(group)
    for r in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        guards[r["id"]+"-stunt"]=polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"])>1:
            guards[r["id"]+"-access"]=line(r["access_link_xz"]).Buffer(.30,16)
    near=[]
    for r in native["placements"]:
        x0,x1=r["along_m"]
        z0=r["face_z"]
        # Full high facade projection including glyph plane (42 mm).
        z1=z0+.045*r["sign"]
        a=rect((x0,min(z0,z1),x1,max(z0,z1)))
        dist,name=min((a.Distance(g),n) for n,g in guards.items())
        assert dist>=.40,(r["id"],name,dist)
        near.append({"id":r["id"],"nearest_guard":name,"m":dist})
    native["guards"]=len(guards)
    native["nearest_guard_per_plate"]=near
    return native


if __name__=="__main__":
    print(json.dumps(audit(json.load(sys.stdin)),indent=2,sort_keys=True))
