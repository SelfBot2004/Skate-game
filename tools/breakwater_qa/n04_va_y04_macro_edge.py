"""Build a bounded N04/VA-Y04 macro-owned edge ramp from the reviewed grade."""
import argparse
import json
import math
from pathlib import Path

from j17_preflight import get, polygon
from j19_surface_export import derivative, macro_height, union
from n04_va_y04_mounted_cut_bound import area, tri_faces
from road_followup_audit import footprint_checks, reserve_geometry

ROOT=Path("examples/breakwater_r74")
RAMP=ROOT/"n04_va_y04_integrated/closed-path-grade.json"
VA=ROOT/"va_y04/VA_Y04.json"
RESULT=ROOT/"n04_va_y04_macro_edge/macro-edge-spec.json"
MARGIN=.12

def xz(p):return p[0],p[2]
def delta(a,b):return b[0]-a[0],b[1]-a[1]
def ad(a,b,s):return a[0]+s*b[0],a[1]+s*b[1]
def normal(v):
    d=math.hypot(*v)
    return v[0]/d,v[1]/d

def shape_rows(selected,g):
    def height(p):return [p[0],macro_height(g,p),p[1]]
    band=[]
    for r in selected:
        a,b=xz(r[0]),xz(r[-1])
        d=normal(delta(a,b))
        band.append([height(ad(a,d,-MARGIN)),*r,height(ad(b,d,MARGIN))])
    d0=normal(delta(xz(band[1][3]),xz(band[0][3])))
    d1=normal(delta(xz(band[-2][3]),xz(band[-1][3])))
    extra0=[height(ad(xz(p),d0,MARGIN)) for p in band[0]]
    extra1=[height(ad(xz(p),d1,MARGIN)) for p in band[-1]]
    return [extra0,*band,extra1]

def build(native):
    original = tri_faces([f for _,f in native])
    va=polygon(json.loads(VA.read_text())["corridor_outline_xz"])
    compound=polygon([[-134,211],[-89,211],[-89,253],[-134,253]])
    grid=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]
    source=json.loads(RAMP.read_text())
    candidates=[]
    for k,rr in enumerate(source["ramps"]):
        for lo in range(len(rr)-2):
            length=0.
            for hi in range(lo+1,len(rr)):
                length+=math.dist(xz(rr[hi-1][2]),xz(rr[hi][2]))
                if length>=1.75:
                    candidates.append((length,k,lo,hi))
    general,wide,land=reserve_geometry()
    guards=general|wide["N04"]
    guards.pop("N04")
    indexed=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    for length,k,lo,hi in sorted(candidates,reverse=True):
        rows=shape_rows(source["ramps"][k][lo:hi+1],grid)
        boundary=[xz(p) for p in rows[0]]
        boundary += [xz(r[-1]) for r in rows[1:-1]]
        boundary += [xz(p) for p in rows[-1][::-1]]
        boundary += [xz(r[0]) for r in rows[-2:0:-1]]
        footprint=polygon(boundary)
        if not footprint.IsValid():
            continue
        distances=[footprint.Distance(p) for p in (original,va,compound)]
        if min(distances)<.05 or not land.Contains(footprint):
            continue
        clears=footprint_checks(footprint,indexed,12)
        if clears[0][0]<=.4:
            continue
        faces=[t for a,b in zip(rows,rows[1:]) for p,q,r,s in zip(a,a[1:],b,b[1:]) for t in [(p,q,r),(q,s,r)]]
        components=union(polygon(list(map(xz,f))) for f in faces)
        a=sum(polygon(list(map(xz,f))).GetArea() for f in faces)
        if any(abs(v-area(footprint))>1e-7 for v in [a,area(components)]):
            continue
        slope=max(derivative(*face) for face in faces)
        if slope>5.3:
            continue
        return dict(scope="OPT_IN_MACRO_ONLY_NO_EXISTING_HARD_SURFACE_CUT",
                    selected_ramp=k,selected_original_row_range=[lo,hi],
                    preserved_observed_lateral_strip_m=1.8,feather_each_side_m=MARGIN,
                    candidate_centreline_m=length,max_triangle_grade_percent=slope,
                    footprint_m2=a,clear_to_native_N04_m=distances[0],
                    clear_to_existing_VA_m=distances[1],clear_to_yard_m=distances[2],
                    reservation_count=len(indexed),closest_reserved_m=clears[0][0],
                    closest_reserved_id=clears[0][1],macro_edge_rows=rows)
    raise SystemExit("No safe macro-only ramp strip with approved edge grade")

def main():
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    out=json.dumps(build(json.loads(a.source.read_text())),separators=(",",":"))+"\n"
    if a.verify: assert RESULT.read_text()==out
    else: RESULT.write_text(out)

if __name__=="__main__": main()
