"""Read-only OGR footprint clearances for a 1.44 m macro-only review strip."""
import json
import math
from pathlib import Path

from j17_preflight import polygon
from j19_surface_export import union
from n04_va_y04_macro_edge import RAMP, xz
from n04_va_y04_s81_owner_cells import OUT, MUTABLE

QA = Path("docs/breakwater-docks/qa")
FEATHER = "N04Arm3RightFeather"
MACRO = "MacroFormationCollision"
WALK = "N04Arm3RightFootway"


def build():
    rows = json.loads(RAMP.read_text())["ramps"][1]
    cells = json.loads(OUT.read_text())["cells"]
    owners = {owner: union(polygon(g[0]) for cell in cells
                          for g in cell["cut"].get(owner, [])) for owner in MUTABLE}
    rim = json.loads((QA/"n04-va-y04-s81-east-rim-grade.json").read_text())["native_east_breakpoints"]
    u, v = rim[-2:]
    witness=100*abs(v[1]-u[1])/math.dist(xz(u),xz(v))
    assert witness > 5.3 and u[3] == v[3] == FEATHER

    def edges(i):
        a, b = (xz(rows[i][j]) for j in (0, -1))
        return a, tuple(s+.8*(t-s) for s,t in zip(a,b))

    def trial(t):
        i = min(int(t), 15)
        a,b = edges(i)
        c,d = edges(i+1)
        lerp = lambda p,q: tuple(x+(t-i)*(y-x) for x,y in zip(p,q))
        pairs = [edges(k) for k in range(12,i+1)]+[(lerp(a,c),lerp(b,d))]
        patch = polygon([p[0] for p in pairs]+[p[1] for p in reversed(pairs)])
        assert patch.IsValid()
        return patch,pairs

    out=[]
    for margin in (.025,.050,.100):
        # The strips are nested: test a thousandth-row monotone boundary.
        lo,hi=0,4000
        while hi-lo>1:
            k=(lo+hi)//2
            patch,_=trial(12+k/1000)
            if (patch.Distance(owners[FEATHER]) >= margin
                    and patch.Distance(owners[WALK]) >= margin
                    and patch.Difference(owners[MACRO]).GetArea() <= 2e-7):
                lo=k
            else:
                hi=k
        if lo:
            t=12+lo/1000
            patch,pairs=trial(t)
            a,b=pairs[-1]
            out.append(dict(margin_m=margin, end_row_index=t, terminal_xz=[a,b],
                            length_along_left_edge_m=sum(math.dist(p[0],q[0]) for p,q in zip(pairs,pairs[1:])),
                            footprint_m2=patch.Intersection(owners[MACRO]).GetArea(), feather_clearance_m=patch.Distance(owners[FEATHER]),
                            walk_clearance_m=patch.Distance(owners[WALK]),
                            outside_macro_m2=patch.Difference(owners[MACRO]).GetArea(),
                            lost_far_edge_run_m=math.dist(b,edges(16)[1])))
    assert len(out)==3
    return dict(status="PLAN_ONLY_MACRO_BYPASS_NOT_CONNECTED", start_row=12,
                nominal_width_m=1.44, original_steep_witness_percent=witness,
                original_grade_limit_percent=5.3, profiles=out)


if __name__=="__main__":
    print(json.dumps(build(), indent=2, sort_keys=True))
