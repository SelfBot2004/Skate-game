"""Honor authored eastern driveway use while retaining bay and manoeuvring envelopes."""
import json
from pathlib import Path
from road_followup_audit import reserve_geometry,mk_index
from next_road_spans import get,geometry,footprint_checks,rect

core,widened,land=reserve_geometry()
r=mk_index()["N10"]
p=get("Breakwater_Docks_Masterplan_R7_1.json")
records={t["id"]:t for t in p["items"]}
features=core|widened["N10"]
features.pop("N10")
# P01's rectangle is a reserve/use outline, not a count of road or a bay.
# N10 explicitly uses its extreme eastern margin. Keep all independent uses.
parking=features.pop("P01")
features["P01_6m_aisle"]=rect([-316,-70,-255,-64])
assert sum(k.startswith("P01-") and k.split("-")[-1].isdigit() for k in features)==44
assert "eastern clear margin" in records["N10"]["description"]
spec=json.loads(Path("examples/breakwater_r74/n10_parking_approach/n10_spans.json").read_text())["spans"][0]
lo,hi=spec["start_m"]-1.25,spec["end_m"]+1.25
def shape(a,b,h):
    return geometry(r["profile"],a,b,h,h,.05)
def neck_dist(g):
    return footprint_checks(g,[(k,v,v.GetEnvelope()) for k,v in features.items()],4.)
g=shape(lo,hi,3.04)
assert g and land.Contains(g)
near=neck_dist(g)
assert near[0][0]>.4
parking_overlap=g.Intersection(parking)
assert parking_overlap.GetEnvelope()[0]>=-260.54000001 and parking_overlap.GetEnvelope()[2]>=-63.25000001
# Audit physical width + both fore/aft extents over the full expected adaptive inset range.
caps=[rect([-260.59,-33.25-s-.90,-254.41,-33.25-s+.07]) if direction<0
      else rect([-260.59,-33.25-s-.07,-254.41,-33.25-s+.90])
      for s,direction in [(spec["start_m"],-1),(spec["end_m"],1)]]
cap_closest=[neck_dist(g)[0] for g in caps]
assert all(d>.40 for d,n in cap_closest),cap_closest
negatives={name:{n:round(d,6) for d,n in neck_dist(alt) if d<.4}
    for name,alt in {"standard_feather":shape(lo,hi,3.33),"north_extra_25cm":shape(lo-.25,hi,3.04),
                     "south_extra_50cm":shape(lo,hi+.50,3.04)}.items()}
assert all(negatives.values())
print(json.dumps(dict(scope="Plan-authorized narrow P01 driveway margin only. Both ends and actual central aisle remain held.",
    row=spec,formation_s_m=[lo,hi],full_asphalt_width_m=5,nominal_kerb_m=.16,outer_formation_m=.54,
    parking_bays_preserved_in_plan=44,parking_outline_overlap_m2=round(parking_overlap.GetArea(),6),
    conservative_cap_clearance_m={n:round(d,6) for d,n in cap_closest},nearest_reserved_m={n:round(d,6) for d,n in near},negative_controls=negatives),indent=2))
