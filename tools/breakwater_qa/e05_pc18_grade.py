"""PC18 design grades only, based on published E05 generator and K3-18 survey."""
import json, math
from j17_preflight import authored_at, get, line, project
from next_road_spans import point

data=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
road=next(r["stations_m_x_z_y"] for r in data["road_profiles"] if r["id"]=="E05")
path=next(r["stations_m_x_z_y"] for rs in data.values() if isinstance(rs,list)
          for r in rs if isinstance(r,dict) and r.get("id")=="K3-18" and "stations_m_x_z_y" in r)
route=next(r for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"] if r["id"]=="K3-18")
core=line(route["points"]).Buffer(route["width"]/2)
def xyz(s,u):
    (x,z),y=authored_at(road,s)
    a,b=[authored_at(road,s+d)[0] for d in (-.12,.12)]
    dx,dz=b[0]-a[0],b[1]-a[1]
    h=math.hypot(dx,dz)
    return (x-u*dz/h,z+u*dx/h),y
def crown(u):
    u=abs(u)
    return .02*(u*u/.48 if u<.24 else u-.12)
def edge(s,u):
    return xyz(s,u)[1]-crown(u)
def worst_grade(fn,a,b):
    n=math.ceil((b-a)/.005)
    delta=(b-a)/n
    ys=[fn(a+i*delta) for i in range(n+1)]
    return max(abs(x-y)*100/delta for x,y in zip(ys,ys[1:]))
out={}
for u in [-3.5,3.5]:
    ss=[(38000+i*5)/1000 for i in range(1201)]
    s_inside=[s for s in ss if core.Intersects(point(xyz(s,u)[0]))]
    lo,hi=min(s_inside)-.005,max(s_inside)+.005
    L=4.5
    # Height restored to full 120mm kerb outside each taper, zero at opening.
    A,B=lo-L,hi+L
    def kerb(s):
        t=max(0.,min(1.,max(lo-s,s-hi)/L))
        return edge(s,u)+.12*t*t*(3-2*t)
    centre=(lo+hi)/2
    # Screen feasible tie-in to path survey, not a constructed ribbon.
    # Use a path point 8m farther than the edge's projected path station.
    at=xyz(centre,u)[0]
    q=project(path,at)
    tie_s=q[1]+(8. if u<0 else -8.)
    tie_xz,tie_y=authored_at(path,tie_s)
    chord=math.dist(at,tie_xz)
    out[str(u)]={
         "path_tie_station_m":tie_s,"path_tie_xz_m":tie_xz,"path_tie_y_m":tie_y,
         "connector_chord_m":chord,
         "connector_average_rise_pct":(tie_y-edge(centre,u))*100/chord,"opening_s_m":[round(lo,6),round(hi,6)],
         "taper_limits_s_m":[round(A,6),round(B,6)],
         "max_kerb_long_grade_pct":round(worst_grade(kerb,A,B),6),
         "flush_edge_mid_xz_m":list(at),"flush_edge_mid_height_m":round(edge(centre,u),6),
         "survey_path_projection":q,"outside_existing_hard_end_margin_m":round(A-31,6)}
print(json.dumps({"stage":"AUTHORED_GRADE_SCREEN_NO_NATIVE_OR_CREDIT","s31_native_generator_crown_y":edge(31,0.),
 "s31_native_generator_edge_y":edge(31,3.5),"s31_full_kerb_y":edge(31,3.5)+.12,
 "survey_path_at_nominal_crossing":project(path,(-66.1,91.)),
 "authoritative_crossing_hold_s_m":[38.983,42.983],"crown_shoulder_crossfall_percent":2.,
 "kernel_sample_step_m":.005,"sides":out},indent=2,sort_keys=True))
