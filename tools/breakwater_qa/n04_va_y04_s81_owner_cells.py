"""Exact per-cell owner subtraction inputs and anchored hard-edge height checks."""
import argparse
import json
from pathlib import Path
from collections import defaultdict

from j17_preflight import polygon
from j19_surface_export import derivative, union
from n04_va_y04_macro_edge import RAMP, xz
from n04_va_y04_mounted_cut_bound import area, tri_faces
from n04_va_y04_portal_edge_screen import surface

OUT=Path("docs/breakwater-docks/qa/n04-va-y04-s81-owner-cells.json")
MUTABLE=("N04Arm3RightFootway","N04Arm3RightFeather","MacroFormationCollision")
TOL=2e-7


def shapes(g):
    if g is not None and not g.IsEmpty():
        if g.GetGeometryName()=="POLYGON":
            yield g
        elif g.GetGeometryName() in {"GEOMETRYCOLLECTION","MULTIPOLYGON"}:
            for i in range(g.GetGeometryCount()):
                yield from shapes(g.GetGeometryRef(i))


def build(native):
    assert native["scope"]=="ACTUAL_UNCHANGED_HELD_DISTRICT_READ_ONLY" and not native["failures"]
    assert native["locked_gate_native_hits"]==10 and native["original_held_panel_native_hits"]==12
    native_faces=native["native_triangles"]
    bases={k:g for k,fs in native_faces.items() if (g:=tri_faces(fs))}
    assert all(k in bases for k in MUTABLE)
    hard=union(g for k,g in bases.items() if k not in MUTABLE)
    rows=json.loads(RAMP.read_text())["ramps"][1]
    cells=[]
    totals=defaultdict(float)
    max_err=0.
    gaps=0.
    for i in range(12,29):
        a,b=rows[i:i+2]
        for j in range(4):
            core=polygon([xz(a[j]),xz(a[j+1]),xz(b[j+1]),xz(b[j])])
            assert core.IsValid() and area(core.Intersection(hard))<TOL
            clipped=[]
            cell={"previous_row":i,"lateral_cell":j,"cut":{}}
            remaining=core.Clone()
            for key in MUTABLE:
                pieces=[q.Clone() for q in shapes(bases[key].Intersection(remaining)) if area(q)>1e-10]
                if not pieces:continue
                assert all(p.IsValid() for p in pieces)
                cell["cut"][key]=[json.loads(p.ExportToJson())["coordinates"] for p in pieces]
                clipped.extend(pieces)
                remaining=remaining.Difference(union(pieces))
                totals[key]+=sum(area(p) for p in pieces)
            if not clipped:
                raise ValueError("missing owner cell")
            split=union(clipped)
            gap=area(core.Difference(split))
            double=sum(area(p) for p in clipped)-area(split)
            max_err=max(max_err,gap,double)
            assert gap<.00003 and double<TOL, (i,j,gap,double)
            gaps+=gap
            cells.append(cell)
    # Walk and kerb must be same height on their explicit terminal boundary,
    # not merely five vertices close to any floor.
    portal=[]
    ab=rows[-1]
    for j in range(4):
        a,b=ab[j:j+2]
        for n in range(17):
            f=(n+.5)/17
            p=[x+(y-x)*f for x,y in zip(a,b)]
            h=surface([("N04Arm3RightFootway",t) for t in native_faces["N04Arm3RightFootway"]],xz(p))
            assert h and abs(h[0]-p[1])<.00010
            portal.append(abs(h[0]-p[1]))
    # Independently coupon the protected, already matched end on its true
    # floor owner. This is not a constant-width side feather: make the
    # shoulders part of the already-owned old paved strip, pinned to its
    # exact geometry and with no new perimeter outside the plan core.
    end_rows=[]
    peak_delta=0.
    floor=bases["N04Arm3RightFootway"]
    floor_faces=[("N04Arm3RightFootway",t) for t in native_faces["N04Arm3RightFootway"]]
    for i in range(24,30):
        row=[]
        for j,f in enumerate((.22,.37,.52,.67,.79,.94)):
            a,b=rows[i][0],rows[i][-1]
            p=[x+(y-x)*f for x,y in zip(a,b)]
            source=surface(floor_faces,xz(p))
            assert source
            h=source[0]
            # Leave the exact original outside edges, plus both ends.
            # At interior points blend the plan height, without changing
            # the s81 portal row or any kerb point.
            n=.6 if 0<j<5 and 24<i<29 else 0.
            h+=n*(p[1]-h)
            peak_delta=max(peak_delta,abs(h-source[0]))
            row.append([p[0],h,p[2]])
        end_rows.append(row)
    cap=polygon([xz(r[0]) for r in end_rows]+[xz(r[-1]) for r in end_rows[::-1]])
    assert floor.Contains(cap) and floor.Boundary().Distance(cap)>.01
    boundary=end_rows[0]+[r[-1] for r in end_rows[1:-1]]+end_rows[-1][::-1]+[r[0] for r in end_rows[-2:0:-1]]
    rim_max=0.
    for a,b in zip(boundary,boundary[1:]+boundary[:1]):
        for i in range(1,10):
            p=[u+(v-u)*i/10 for u,v in zip(a,b)]
            source=surface(floor_faces,xz(p))
            assert source
            rim_max=max(rim_max,abs(source[0]-p[1]))
    grades=[derivative(*t) for a,b in zip(end_rows,end_rows[1:])
            for p,q,r,s in zip(a,a[1:],b,b[1:]) for t in [(p,q,r),(q,s,r)]]
    return {"scope":"exclusive replacement inputs only; not installed",
            "source_host":native["host"],"initial_ramp_row":12,"original_s81_portal_row":29,
            "exact_owner_cut_m2":{k:round(v,9) for k,v in totals.items()},
            "max_cell_gap_or_duplicate_m2":max_err,"total_unassigned_area_m2":gaps,
            "hard_owner_cut_allowed_m2":0.,
            "specific_original_walk_portal_probes":len(portal),
            "max_portal_source_error_mm":1000*max(portal),
            "before_locked_gate_hits":10,"before_original_holds_hits":12,
            "portal_end_same_owner_grading_coupon":{
                "rows":[24,29],"owner":"N04Arm3RightFootway","left_right_plan_fractions":[.22,.94],
                "width_m":1.8*(.94-.22),"clearance_to_original_footway_parent_edge_m":floor.Boundary().Distance(cap),
                "grade_excluding_continuous_native_rim_mismatch_percent":max(grades),
                "peak_reviewed_plan_displacement_mm":1000*peak_delta,
                "fits_simple_triangle_grade_limit":max(grades)<=5.3,
                "worst_unsplit_rim_source_height_error_mm":1000*rim_max,
                "construction_rows":end_rows},
            "cells":cells}


def main():
    cli=argparse.ArgumentParser()
    cli.add_argument("native_export",type=Path)
    cli.add_argument("--verify",action="store_true")
    opts=cli.parse_args()
    compiled=json.dumps(build(json.loads(opts.native_export.read_text())),separators=(",",":"))+"\n"
    if opts.verify:
        assert compiled==OUT.read_text()
    else:
        OUT.write_text(compiled)


if __name__=="__main__":main()
