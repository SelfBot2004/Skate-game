"""Plan-only W402 grade-owner handoff; old hard footprint and barriers untouched."""
import json

from w402_lower_extension_screen import add, scale, strip, polygon, context, footprint_checks, CLEAR

def screen():
    a,v,_,guards,land=context()
    old=guards.pop("W402LowerFootway")
    axis=lambda s: add(a,scale(s,v))
    side=(-v[1],v[0]) # west
    def at(s,u):
        return add(axis(s),scale(u,side))
    def run(stations):
        g=polygon([at(s,w) for s,w in stations]+[at(s,-1.5) for s,w in reversed(stations)])
        n=footprint_checks(g,[(k,p,p.GetEnvelope()) for k,p in guards.items()],5)
        old_hard_zone=strip(axis(10),axis(20.75),v,2)
        return dict(stations_west_m=stations, land=bool(land.Contains(g)), closest_m={k:round(d,8) for d,k in n[:8]},
                    prior_envelope_overlap_m2=round(g.Intersection(old).GetArea(),8),
                    prior_hard_overlap_m2=round(g.Intersection(old).Intersection(old_hard_zone).GetArea(),8),
                    passes_plan=bool(land.Contains(g) and n and n[0][0]>=CLEAR))
    preferred=run([(6.75,1.375),(7.5,1.375),(7.875,1.5),(10,1.5)])
    early=run([(5.5,1.375),(7.5,1.375),(7.875,1.5),(10,1.5)])
    full=run([(6.75,1.5),(10,1.5)])
    assert preferred["passes_plan"] and not early["passes_plan"] and not full["passes_plan"]
    assert preferred["prior_envelope_overlap_m2"] > 0 and preferred["prior_hard_overlap_m2"]==0
    return dict(scope="HELD_PLAN_NOT_INSTALLED",guards=len(guards),new_hard_m=[7.75,10.0],
                old_hard_m=[10,20.75],clear_width_m=2.5,gate_m=CLEAR,
                preferred=preferred,early_minimum_kerb_control=early,full_width_tie_control=full)

if __name__=="__main__":
    print(json.dumps(screen(),indent=2))
