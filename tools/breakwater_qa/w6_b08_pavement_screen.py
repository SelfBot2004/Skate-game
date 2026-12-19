"""Exact rectangular W6-B08 footprint; does not authorize opening any access."""
import json
from next_road_spans import get, polygon, line, footprint_checks
from n08_crossing_approaches import reserves

plan=get("Breakwater_Docks_Masterplan_R7_1.json")
traffic=get("R7_2_Traffic_and_Detail_Register.json")
overlay=get("R7_4_Integration_and_Stunt_Register.json")
walk=next(x for x in plan["items"] if x["id"]=="W6-B08")
assert walk["width"]==2.0
guards=reserves("N08",traffic,plan,overlay)
del guards["W6-B08"]
n08=next(x for x in plan["items"] if x["id"]=="N08")
guards["N08 survey centre corridor + conservative formation"]=line(n08["points"]).Buffer(6.35,24)
def area(a,b):
    return polygon([(a,306.84),(a,309.16),(b,309.16),(b,306.84)])
g=area(-140.0,-114.5)
assert polygon(plan["land_polygon"]).Contains(g)
axis=line(walk["points"])
assert all(axis.Distance(line([(a,308.),(b,308.)]))<1e-8 for a,b in [(-140.0,-114.5)])
hits=footprint_checks(g,[(k,v,v.GetEnvelope()) for k,v in guards.items()],8.)
assert hits and hits[0][0]>=.4,hits
negative={k:round(area(-145.,-114.5).Intersection(v).GetArea(),6) for k,v in guards.items() if v.Intersects(area(-145.,-114.5))}
assert min(negative[k] for k in ["K3-22","K3-23","K5-12"])>0.
print(json.dumps(dict(status="PLAN_SCREEN_ONLY_ALL_CONNECTIONS_HELD",plan="W6-B08",survey_limits_x=[-140.0,-114.5],centre_z=308.,metres=25.5,
    paving_m=2.,kerbs_each_m=.16,footprint_m2=round(g.GetArea(),6),protected_distance_m={k:round(v,6) for v,k in hits},
    overshoot_negative_intersection_m2=negative,features_screened=len(guards)),indent=2))
