"""Native-source lip height and exact longitudinal return feasibility, no mount."""
import json
from pathlib import Path

from e05_pc18_k307_off_hold import macro
from next_road_spans import get, line, point, polygon
from w402_lower_extension_screen import context

BASE=Path("docs/breakwater-docks/qa")


def audit():
    region=json.loads((BASE/"w402-east-original-source.json").read_text())
    witness=json.loads((BASE/"west-footway-native-footprints.json").read_text())
    caps=witness["walk"]["W402LowerFootway"]["caps"]
    _,v,*_=context()
    side=(-v[1],v[0])
    grid=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]
    limit=.053
    out={}
    for s,sign,cap in ((10.75,-1,caps[0]),(13.75,1,caps[1])):
        points={p["offset_m"]:p["xyz"] for fs in region["triangles"].values()
                for f in fs for p in f["v"] if p["station_m"]==s}
        deck=points[-1.25]
        w=3.25
        outer=(deck[0]-w*side[0],deck[2]-w*side[1])
        def h(u):
            return macro(grid,outer[0]+u*side[0],outer[1]+u*side[1])
        a=points[-1.375]
        t=3.125/w
        new_y=(2*t**3-3*t*t+1)*h(0)+(t**3-2*t*t+t)*(h(.002)-h(-.002))/.004*w \
                  +(-2*t**3+3*t*t)*deck[1]+(t**3-t*t)*(-.012*w)
        drop=abs(new_y-a[1])
        xz=a[0],a[2]
        ray=line([xz,[p+q*sign*12. for p,q in zip(xz,v)]])
        stop=ray.Intersection(polygon(cap))
        assert not stop.IsEmpty()
        clear=point(xz).Distance(stop)
        out[str(s)]={"old_shoulder_xyz":a,"candidate_lip_y_m":new_y,"vertical_gap_m":drop,
                    "first_exact_original_panel_surface_m":clear,
                    "minimum_grade_before_panel_pct":100.*drop/clear,
                    "minimum_run_at_grade_limit_m":drop/limit,
                    "runs_fit_between_lip_and_panel":drop/limit<=clear}
    assert not out["10.75"]["runs_fit_between_lip_and_panel"]
    return {"scope":"No floor or cap changed. Necessary chord conditions only at outer kerb toe; north not a grade or ownership certification.",
            "offset_m":-1.375,"grade_limit_pct":limit*100.,
            "longitudinal_returns":out,"south_requirement":"Exact retained cap prohibits a longitudinal grade return. Use physically tested side-lip exclusion, not an exposed step.",
            "emitted_usable_station_width_m":[11.,13.5]}


if __name__=="__main__":
    print(json.dumps(audit(),indent=2,sort_keys=True))
