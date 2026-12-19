"""Preflight three short reserve formations against mapped and Godot-exported footprints."""
import argparse
import hashlib
import json
from pathlib import Path
from next_road_spans import CAP, CLEAR, geometry, footprint_checks, polygon, rect
from road_followup_audit import LAYOUTS, manifest_rows, mk_index, reserve_geometry
from road_additive_batch import runtime_formation_audit, runtime_claims

TARGET=Path("examples/breakwater_r74/road_batch_followup/reserve_spans.json")
ROWS=[
    dict(id="ReserveN02Lower",road="N02",start_m=9.75,end_m=16.75,section="right"),
    dict(id="ReserveR401Spur",road="R401",start_m=360.,end_m=366.25,section="maintenance"),
    dict(id="ReserveR402Upper",road="R402",start_m=40.25,end_m=44.75,section="dual"),
]
def build(witness,peer_paths):
    terrain=json.loads(witness.read_text())
    assert len(terrain["native_cuts"])==7 and len(terrain["caps"])==34 and len(terrain["prop_aabb_xz"])==670
    existing=({f"NativeCap:{k}":polygon(v) for k,v in terrain["caps"].items()} |
              {f"NativeProp:{k}":rect(v) for k,v in terrain["prop_aabb_xz"].items()})
    for key,ps in terrain["native_cuts"].items():
        for i,p in enumerate(ps):
            g=polygon(p)
            if g.IsValid() and g.GetArea()>0:existing[f"NativeCut:{key}:{i}"]=g
    common,widened,land=reserve_geometry()
    roads=mk_index()
    _,older=manifest_rows()
    def envelope(row):
        r=roads[row["road"]]
        section={"dual":"dual_walk","left":"left_walk","right":"right_walk"}.get(row["section"],row["section"])
        d1,d2=LAYOUTS[section]
        lo,hi=row["hard_s_m"]
        return geometry(r["profile"],lo-CAP,hi+CAP,r["width_m"]/2+d1,r["width_m"]/2+d2,.05)
    peers=older+runtime_claims(peer_paths)
    reservations={f"Peer:{x['id']}":envelope(x) for x in peers}
    assert all(g is not None for g in reservations.values())
    accepted=[]; results=[]
    for row in ROWS:
        id=row["road"]
        q=dict(row,hard_s_m=[row["start_m"],row["end_m"]])
        g=envelope(q)
        if g is None or not land.Contains(g) or g.Distance(land.Boundary())<CLEAR:
            results.append(dict(id=row["id"],accepted=False,reason="invalid envelope or land edge"))
            continue
        plan=common|widened.get(id,{})|reservations
        plan.pop(id,None)
        witnesses={}
        passes=[]
        for name,guards in [("plan_or_peer",plan),("existing_native",existing)]:
            pairs=footprint_checks(g,[(k,v,v.GetEnvelope()) for k,v in guards.items()],4.)
            passes.append(not pairs or pairs[0][0]>=CLEAR)
            witnesses[name]=[dict(id=k,clearance_m=round(d,6)) for d,k in pairs[:5]]
        clear=all(passes)
        results.append(dict(id=row["id"],hard_s_m=q["hard_s_m"],accepted=clear,witnesses=witnesses,
            land_edge_m=round(g.Distance(land.Boundary()),6),formation_m2=round(g.GetArea(),6)))
        if not clear:continue
        accepted.append(row); reservations[f"Peer:{q['id']}"]=g
    proposed=[dict(x,hard_s_m=[x["start_m"],x["end_m"]]) for x in accepted]
    ar=runtime_formation_audit(roads,older+proposed+peers[len(older):])
    ids={x["id"] for x in accepted}
    assert not any(set(x["pair"])&ids for x in ar["pair_issues"])
    assert not any(x["id"] in ids for x in ar["station_issues"])
    return accepted,dict(status="OPT_IN_FORMATION_PREFLIGHT_ONLY_NO_NATIVE_ADDITION",results=results,
                accepted_new_hard_m=sum(x["end_m"]-x["start_m"] for x in accepted),
                checked_actual_footprints=len(existing),baseline_native_export_sha256=hashlib.sha256(witness.read_bytes()).hexdigest(),
                limits=["Existing native extents are from the Pass4 Godot export. Heavy and follow-up peer extents use authored ribbons.",
                        "The proposed strips have no real edge support, physical cap or rider evidence until the native gate runs."])

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native_pass4_witness",type=Path)
    p.add_argument("--peer-manifest",action="append",default=[],type=Path)
    args=p.parse_args()
    rows,report=build(args.native_pass4_witness,args.peer_manifest)
    TARGET.write_text(json.dumps({"spans":rows},indent=2)+"\n")
    print(json.dumps(report,indent=2))
