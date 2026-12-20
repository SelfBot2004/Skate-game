"""Exact W404 plane and native compact replay summary."""
import argparse,json,math,struct
from fractions import Fraction as F
from pathlib import Path
from hashlib import sha256
from next_road_spans import polygon,point
from w404_miter_priority import insert
f32=lambda x:struct.unpack("<f",struct.pack("<f",x))[0]
def plan(t):
    a,b,c=[[F(f32(x)) for x in r] for r in t]
    d=[y-x for x,y in zip(a,b)];e=[y-x for x,y in zip(a,c)]
    det=d[0]*e[2]-d[2]*e[0]
    dx=(d[1]*e[2]-d[2]*e[1])/det;dz=(d[0]*e[1]-d[1]*e[0])/det
    return lambda x,z:a[1]+dx*(F(x)-a[0])+dz*(F(z)-a[2])
def main():
    q=argparse.ArgumentParser(description=__doc__)
    for s in ("source","rejection","candidate","log"):q.add_argument(s,type=Path)
    a=q.parse_args(); raw=a.source.read_bytes();src=json.loads(raw)
    rej=json.loads(a.rejection.read_text());can=json.loads(a.candidate.read_text())
    p="W404_COMPACT_STRICT "
    n=json.loads(next(l.removeprefix(p) for l in a.log.read_text().splitlines() if l.startswith(p)))
    old={i:t for i,*t in src["local_macro_faces"]["faces_world_xyz"]}
    assert can["source_sha256"]==sha256(raw).hexdigest() and len(old)==172 and len(can["retained_macro_nearby"])==183
    assert n["source"]==n["reconstructed"]
    changed=[r["at_xz"] for r,s in zip(n["source"],n["cut"]) if r["hit"]!=s["hit"]]
    assert len(changed)==16
    tie=[-441.,96.5]
    two=[next(w["hit"] for w in n[k] if w["at_xz"]==tie) for k in ("bare_forward","bare_reverse")]
    delta=abs(two[0]["normal"][2]-two[1]["normal"][2])
    act=next(w for w in rej["exterior_deltas"] if w["at_xz"]==tie)
    assert [r["source_face"] for r in two]==[14950,14951] and two[0]["position"]==two[1]["position"]
    assert abs(delta-act["normal_distance"])<1e-17 and tie not in changed
    deck=insert(1.25)
    fixed={13631:[(-440.5,90.),(-440.,88.5)],13632:[(-440.,88.5)],14358:[(-440.5,90.)],
           14359:[(-440.5,91.5),(-440.5,95.)],14360:[(-437.5,91.5)],14364:[(-437.5,95.)]}
    measured={}
    for i,ps in fixed.items():
        g=polygon([(x,z) for x,y,z in old[i]])
        area=g.Intersection(deck).GetArea();assert area>0
        Y=plan(old[i]); pins=[]
        for x,z in ps:
            assert g.Distance(point((x,z)))<1e-9
            y=Y(x,z); dy=float(F(f32(float(y)))-y)*1e9
            assert dy!=0
            pins.append({"xz":[x,z],"nearest_binary32_height_delta_nm":dy})
        measured[i]={"required_clear_deck_overlap_m2":area,"nominal_rim_pins":pins}
    tip=[-440.25,1.10099995136261,96.];x,z=-440.25,95.
    assert tip in src["original_arms"]["W404WestArmFootway"]["retained_terminal_ring_world_xyz"]
    assert deck.Distance(point((x,z)))==0.
    y=float(plan(old[14359])(x,z));grade=100*abs(tip[1]-y)/math.dist((tip[0],tip[2]),(x,z));assert grade>5.3
    print(json.dumps(dict(scope="bounded rejection evidence only, no accepted join",
     source_sha256=sha256(raw).hexdigest(),candidate_sha256=sha256(a.candidate.read_bytes()).hexdigest(),
     coordinates_with_compact_cut_differences_xz=changed,faces_before=172,faces_cut=183,
     exact_same_source_control_points=len(n["source"]),touching_old_sources=measured,
     original_as_deck_required_grade={"from_original_hard_pin_xyz":tip,"face_14359_xyz":[x,y,z],"grade_pct":grade},
     shared_edge={"at_xz":tie,"two_face_orders":two,"full_host_matching_normal_delta":delta}),sort_keys=True,indent=2))
if __name__=="__main__":main()
