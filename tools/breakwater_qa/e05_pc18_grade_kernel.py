"""Generate a temporary section table for the isolated native E05/E05-PC18 gate."""
import json
import math
from pathlib import Path
from j17_preflight import authored_at, get, line
from next_road_spans import point
from e05_pc18_ownership_screen import taper_form
from east_link_reservations import guards

LOW, HIGH = 31., 48.505
RECOVERY = 3.28
OPEN = [[41.035,45.225],[36.740,40.930]]

def audit(road):
    route=next(r for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"] if r["id"]=="K3-18")
    corridor=line(route["points"]).Buffer(route["width"]/2)
    lows_highs=[]
    for sign, (lo,hi) in zip((-1,1),OPEN):
        track=[]
        for u in [sign*(3.5+i*.02) for i in range(9)]:
            hits=[]
            for s in (i*.005 for i in range(6400,10000)):
                (x,z),_=authored_at(road,s)
                a,b=(authored_at(road,s+d)[0] for d in (-.12,.12))
                dx,dz=b[0]-a[0],b[1]-a[1]
                span=math.hypot(dx,dz)
                if corridor.Intersects(point((x-u*dz/span,z+u*dx/span))):
                    hits.append(s)
            assert hits and lo<=min(hits)-.004 and hi>=max(hits)+.004
            track.append([round(u,3),min(hits),max(hits)])
        lows_highs.append(track)
    previous=taper_form(road,LOW,48.505,44.233,.39,-1)
    proposed=taper_form(road,LOW,49.725,44.233,.39,-1)
    reserved=guards("E05",get("R7_2_Traffic_and_Detail_Register.json"))
    added=proposed.Difference(previous)
    overlap={k:v.Intersection(added).GetArea() for k,v in reserved.items() if v.Intersects(added)}
    return dict(openings=OPEN,full_kerb_track_samples=lows_highs,ending_station_m=HIGH,rejected_cubic_end_station_m=49.725,recovery_length_m=RECOVERY,extension_new_plan_area_m2=added.GetArea(),extension_intersections_m2=overlap,guards_checked=len(reserved),retained_envelope_k3_07_clearance_m=previous.Distance(reserved["K3-07"]))

def sections():
    data = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    road = next(r["stations_m_x_z_y"] for r in data["road_profiles"] if r["id"] == "E05")
    marks = {LOW,HIGH,*(s/40 for s in range(1241,math.ceil(40*HIGH)))}
    for lo,hi in OPEN:
        marks.update((lo,hi,lo-RECOVERY,hi+RECOVERY))
    for row in road:
        if LOW <= row[0] <= HIGH:
            marks.add(row[0])
    out = []
    for s in sorted(marks):
        (x,z),y = authored_at(road,s)
        (ax,az), (bx,bz) = (authored_at(road,s+d)[0] for d in (-.12,.12))
        length=math.hypot(bx-ax,bz-az)
        out.append([s,x,y,z,(az-bz)/length,(bx-ax)/length])
    return out

if __name__ == "__main__":
    import sys
    if "--audit" in sys.argv:
        data=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
        road=next(r["stations_m_x_z_y"] for r in data["road_profiles"] if r["id"]=="E05")
        print(json.dumps(audit(road),indent=2,sort_keys=True))
    else:
        print(json.dumps(sections(), separators=(",",":")))
