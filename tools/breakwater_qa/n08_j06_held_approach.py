"""Keep J06/J15/PC15 closed while independently checking the N08 portal advance."""
import argparse
import json
from pathlib import Path

from n08_crossing_approaches import distances, native_polygon, reserves, smoother
from n08_gap_screen import authored_at, shift, station_grid
from next_road_spans import get, line, point, polygon

START, END = 13.75, 72.25
HEADROOM = .40

def smoothstep(s,a,b):
    t=min(1.,max(0.,(s-a)/(b-a)))
    return t*t*(3.-2.*t)

def audit(engine=None):
    road="N08"
    traffic=get("R7_2_Traffic_and_Detail_Register.json")
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    levels=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    overlay=get("R7_4_Integration_and_Stunt_Register.json")
    features=reserves(road,traffic,plan,overlay)
    j15=next(x for x in traffic["junctions"] if x["id"]=="J15")
    crossing=next(x for x in traffic["physical_crossing_candidates"] if x["id"]=="PC15")
    features["J15"]=point(j15["point_xz"]).Buffer(8.,24)
    for i,ends in enumerate(crossing["ends"],1):
        features[f"PC15:{i}"]=line(ends).Buffer(6.,24)
    marking=next(r for r in traffic["roads"] if r["road"]==road)
    hold=next(x for x in marking["sections"] if x["from_m"]==0)
    assert hold["type"]=="hold" and hold["to_m"]<START-1.25
    profile=next(x["stations_m_x_z_y"] for x in levels["road_profiles"] if x["id"]==road)
    center=lambda s:authored_at(profile,s)[0]
    rows=station_grid(START-1.25,END+1.25,.05)
    west=lambda s:4.33+1.78*smoother(s,15.5,17.75)
    east=lambda s:6.11-1.46*smoothstep(s,35.,43.5)*(1.-smoothstep(s,46.5,55.))
    geometry=polygon([shift(center,s,-west(s)) for s in rows]+[shift(center,s,east(s)) for s in rows[::-1]])
    assert geometry.IsValid() and geometry.GetArea()>0
    nearest=distances(geometry,features)
    assert min(nearest.values())>=HEADROOM
    def cluster(g):
        return {k:round(g.Distance(v),6) for k,v in features.items() if k in {"J06","J15"} or k.startswith("PC15:")}
    old_full=polygon([shift(center,s,-6.11) for s in station_grid(START-1.25,17.75,.05)]+
                     [shift(center,s,6.11) for s in station_grid(START-1.25,17.75,.05)[::-1]])
    assert old_full.Intersection(features["L-N08-01"]).GetArea()>0.
    # The near-J09 post-PC24 markup segment is explicitly not claimed as geometry.
    tail=next(x for x in marking["sections"] if x["from_m"]==163.)
    out={"status":"ALTERNATE_HELD_DOCK_ROAD_ONLY_J06_J15_PC15_UNBUILT",
         "total_hard_s_m":[START,END],"additional_hard_s_m":[START,17.75],
         "added_m":17.75-START,"formation_s_m":[START-1.25,END+1.25],
         "registered_chainage_clearance_before_formation_m":round(START-1.25-hold["to_m"],6),
         "planned_cluster_clearance_m":cluster(geometry),"planned_nearest_m":nearest,
         "unmodified_full_width_approach_lamp_overlap_m2":round(old_full.Intersection(features["L-N08-01"]).GetArea(),6),
         "held_j09_post_pc24_available_before_clearance_m":round(tail["to_m"]-tail["from_m"]-2*1.25,6)}
    if engine:
        d=json.loads(engine.read_text())
        floor=native_polygon(d["regions"])
        near=distances(floor,features)
        assert min(near.values())>=HEADROOM
        caps={}
        assert len(d["outer_holds"])==2
        for name,r in d["outer_holds"].items():
            g=polygon(r)
            distances_m=distances(g,features)
            assert min(distances_m.values())>=HEADROOM
            caps[name]={"nearest_m":distances_m,"cluster_m":cluster(g)}
        out.update(native_nearest_m=near,native_cluster_clearance_m=cluster(floor),native_formation_area_m2=round(floor.GetArea(),6),native_caps=caps)
    return out

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--native",type=Path)
    a=p.parse_args()
    print(json.dumps(audit(a.native),indent=2))
