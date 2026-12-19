"""Check reserved footprint buffers for the two off-lane E01 rehearsal boards."""
import argparse
import json
import math
from pathlib import Path
from j17_preflight import authored_at
from next_road_spans import footprint_checks, get, point
from road_followup_audit import reserve_geometry

def build(native=None):
    common, own, land = reserve_geometry()
    common.update(own["E01"])
    common.pop("E01")
    guards=[(key,g,g.GetEnvelope()) for key,g in common.items()]
    profile=next(row["stations_m_x_z_y"] for row in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if row["id"]=="E01")
    def xy(s):
        return authored_at(profile,s)[0]
    out=[]
    for s in (142.,166.):
        x,z=xy(s)
        a,b=xy(s-.12),xy(s+.12)
        dx,dz=b[0]-a[0],b[1]-a[1]
        h=math.hypot(dx,dz)
        p=x-8.5*dz/h,z+8.5*dx/h
        footprint=point(p).Buffer(1.02,24)
        assert land.Contains(footprint)
        nearest=footprint_checks(footprint,guards,14.)
        assert len(nearest)>0 and nearest[0][0]>=.40,nearest
        result=dict(station=s,design_center_xz=[round(v,6) for v in p],footprint_envelope_radius_m=1.02,
                    nominal_clearance_from_6_26m_road_formation_m=round(8.5-1.02-6.26,6),
                    nearest_reserves=[dict(id=i,clearance_m=round(d,6)) for d,i in nearest[:7]])
        if native is not None:
            actual=next(r["xz"] for r in native["installed"] if r["station"]==s)
            d=math.dist(p,actual)
            assert d<.005,d
            result["native_axis_difference_mm"]=round(d*1000,5)
        out.append(result)
    return dict(status="OFF_LANE_VISUAL_QA_MARKERS_ONLY",tested_reserves=len(guards),preview_caps_held=True,markers=out)
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--native",type=Path)
    a=p.parse_args()
    n=json.loads(a.native.read_text()) if a.native else None
    print(json.dumps(build(n),indent=2))
