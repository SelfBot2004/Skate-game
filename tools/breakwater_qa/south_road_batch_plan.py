"""Screen south road batch formation with full design and inherited clearances."""
import json
from pathlib import Path

from next_road_spans import (
 ADVISORY, CAP, CLEAR, footprint_checks, geometry, get, line, point, polygon, registered_buffers, site,
)
def screen_local():
 t=get("R7_2_Traffic_and_Detail_Register.json"); p=get("Breakwater_Docks_Masterplan_R7_1.json"); ov=get("R7_4_Integration_and_Stunt_Register.json")
 st=get("R74_Road_Staging_Public_Handoff.json")
 pro={r["id"]:r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]};pro.update({r["id"]:r["stations_m_x_z_y"] for r in ov["terrain_profile_overrides"]})
 sp={}
 for q in p["items"]:
  if q["layer"] not in ADVISORY:
   g=site(q)
   if g and not g.IsEmpty():sp[q["id"]]=g if g.IsValid() else g.MakeValid()
 for r in t["physical_crossing_candidates"]:
  for i,e in enumerate(r["ends"]):sp[f'{r["id"]}:{i+1}']=line(e).Buffer(.50,16)
 for r in t["junctions"]:sp[r["id"]]=point(r["point_xz"]).Buffer(.75,16)
 for r in ov["ground_stunt_assembly_register"]:
  sp["R74:"+r["id"]]=polygon(r["envelope_polygon_xz"])
  if len(r["access_link_xz"])>1:sp["R74-link:"+r["id"]]=line(r["access_link_xz"]).Buffer(.30,16)
 opts={"dual":(2.61,2.61),"left":(2.61,.83),"right":(.83,2.61),"maintenance":(.83,.83)}
 selected=json.loads(Path("examples/breakwater_r74/road_batch/south_spans.json").read_text())["spans"]
 reports=[]
 roads={q["road"]:q for q in t["roads"]}
 for row in selected:
  key=row["road"]
  road=roads[key]
  w=road["width_m"]/2
  profile=pro[key]
  wide=registered_buffers(t).get(key,{})
  own={k:g for k,g in sp.items() if k!=key}
  own.update(wide)
  checks=[(k,g,g.GetEnvelope()) for k,g in own.items()]
  hold=[(q["from_m"],q["to_m"]) for q in road["sections"] if q["type"]=="hold"]
  staged=[(q["s_m"][0]-CAP,q["s_m"][1]+CAP) for q in st.get(key,[])]
  a,b=row["start_m"]-CAP,row["end_m"]+CAP
  assert not any(a<hi and b>lo for lo,hi in hold+staged),row
  d0,d1=opts[row["section"]]
  g=geometry(profile,a,b,w+d0,w+d1,.10)
  assert g is not None and not footprint_checks(g,checks,CLEAR),row
  nearest=footprint_checks(g,checks,10.)
  reports.append({**row,"length_m":row["end_m"]-row["start_m"],"width_m":w*2,
   "formation_m2":round(g.GetArea(),4),"formation_m":[a,b],
   "closest_plan_reserves":[{"id":k,"clearance_m":round(d,6)} for d,k in nearest[:3]]})
 print(json.dumps({"status":"VALIDATED_PLAN_ONLY_NO_OPENING","new_hard_length_m":sum(r["length_m"] for r in reports),"formation_bounds_validated":len(reports),"source_feature_count":len(sp),"minimum_clearance_m":CLEAR,"rows":reports,
 "unplaced":{"R404":"Combined driveway bend and protected entrance reservations failed the screened full asphalt and shoulders.",
 "R406":"No matching survey or traffic register ID.",
 "N05CampusExisting":"s47.75–69.50 excluded as previously staged.", "N06":"Remaining extents behind surveyed crossings, junctions and protected ribbons; both new windows remain isolated."}},indent=2,ensure_ascii=False))
if __name__=="__main__":screen_local()
