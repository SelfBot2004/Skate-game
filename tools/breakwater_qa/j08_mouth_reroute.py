"""Bounded negative-shoulder route screen around J08's old mouth."""
import json,math,sys
from pathlib import Path
from j08_macro_source_cut import area,f32,flatten,ogr,poly
from j08_lattice_remainder import union,polygons
from n05_b03_single_face import cdt_wkb
from j08_compact_absorb_screen import audit

def cross(a,b):return a[0]*b[1]-a[1]*b[0]
def sub(a,b):return (a[0]-b[0],a[1]-b[1])
def tuples(poly):
    for p in polygons(poly):
        for j in range(p.GetGeometryCount()):
            yield p.GetGeometryRef(j).GetPoints()

def run(q):
    load=lambda k:json.loads((q/f'j08-native-{k}.json').read_text())
    request=load('macro-request')
    quads=request['downstream_cut_quads']
    old=union(poly(flatten(r['world'])) for r in load('macro-source')['faces'])
    original=union(poly(x) for x in quads)
    hard=union(poly(t) for t in load('macro-carriageway-emitted')['Carriageway'])
    _,_,guards,n12,land=audit(footprint_only=True)
    reserves={k:g for k,g in guards.items() if k not in ('N03','N12') and g.Distance(original)<1.0}
    left=[q[1] for q in quads]+[quads[-1][2]]
    right=[q[0] for q in quads]+[quads[-1][3]]
    witnesses=[]
    pset=json.loads((q/'j08-independent-baseline-native.json').read_text())
    for w in pset['floor_state']:
        if len(w)==5:
            g=ogr.Geometry(ogr.wkbPoint);g.AddPoint_2D(*w[3][::2]);witnesses.append(g)
    latch=load('exact-lattice-selection')['faces']
    patches=union(poly(flatten(t)) for t in latch)
    rows=[]
    selected=None
    fixed_anchor=[-86.58160139908343,323.20867882070246]
    old_pins=sorted({tuple(v[::2]) for f in load('macro-source')['faces'] for v in f['world']
                    if math.dist(v[::2],fixed_anchor)<.04})
    options=[(0,8,None,None)]+[(a,e,None,None) for a in (-.2,-.1,-.05,-.025,-.01,.01,.025,.05,.1,.2) for e in (6,8,10)]
    options += [(.01,6,i,k) for i in (2,3,4) for k in old_pins]
    for amt,end,pin_idx,pin_xy in options:
        moved=[]
        for j,(a,b) in enumerate(zip(left,right)):
            gain=min(j/1.5,1.)*min(max((end-j)/2.0,0.),1.)
            xz=sub(b,a); l=math.hypot(*xz)
            moved.append([f32(n+amt*gain*d/l) for n,d in zip(a,xz)] if amt and gain else list(a))
        if pin_idx is not None:
            moved[pin_idx]=pin_xy
        cand=poly(moved+list(reversed(right)))
        if not cand.IsValid():
            rows.append(dict(offset_m=amt,end_pin=end, hinge_index=pin_idx,hinge_xz=pin_xy,invalid=True));continue
        added=cand.Difference(original)
        removed=original.Difference(cand)
        invalid_guards=[k for k,g in reserves.items() if area(g.Intersection(added))>0]
        # Classify new nonrepresentable mouth corners only on the newly cut boundary.
        desired=old.Difference(cand)
        non_f32=0; non_f32_xz=[]
        for ring in tuples(desired):
            seq=ring[:-1]
            for i,b in enumerate(seq):
                if b==tuple(map(f32,b)):continue
                a=seq[i-1];c=seq[(i+1)%len(seq)]
                dd=cross(sub(b,a),sub(c,b))
                p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(*b)
                if dd!=0 and cand.Boundary().Distance(p)<1e-10: non_f32+=1; non_f32_xz.append(list(b))
        rows.append(dict(offset_m=amt,end_pin=end, hinge_index=pin_idx,hinge_xz=pin_xy,cutter_non_f32_turns=non_f32,non_f32_xz=non_f32_xz,
          hard_lost_m2=area(hard.Intersection(removed)),added_m2=area(added),removed_m2=area(removed),
          n12_existing_m=cand.Distance(n12),new_reserve_overlap=invalid_guards,
          protected_rays_new_cut=sum(added.Intersects(p) for p in witnesses),
          protected_coupon_overlap_m2=area(patches.Intersection(cand)),
          on_land=land.Contains(cand)))
        if non_f32==0 and not invalid_guards and not rows[-1]["hard_lost_m2"] and not area(added) and not rows[-1]["protected_rays_new_cut"] and not rows[-1]["protected_coupon_overlap_m2"] and rows[-1]["on_land"] and (selected is None or rows[-1]["removed_m2"]<selected[0]["removed_m2"]):
            selected=(rows[-1],cand,[*moved,*reversed(right)])
    if selected is None:
        return {"variants":rows,"smallest_valid":None}
    row,cand,boundary=selected
    affected=[poly(flatten(f["world"])) for f in load("macro-source")["faces"] if area(poly(flatten(f["world"])).Intersection(cand))]
    d=union(affected).Difference(cand)
    assert area(patches.Difference(d))==0
    remainder=d.Difference(patches)
    nominal,actual=[],[]
    for component in polygons(remainder):
        for tri in polygons(cdt_wkb(component)):
            points=tri.GetGeometryRef(0).GetPoints()[:-1]
            nominal.append(tri)
            g=poly([list(map(f32,v)) for v in points])
            if area(g)>0: actual.append(g)
    dense=union([*nominal,*list(polygons(patches))])
    native=union([*actual,*list(polygons(patches))])
    return {"variants":rows,"smallest_valid":row,"selected_boundary_world_f32":boundary,
            "affected_only_projected_remainder":{"source_faces":len(affected),
             "nominal_triangles":len(nominal),"nominal_symdiff_m2":area(d.SymDifference(dense)),
             "f32_holes_m2":area(d.Difference(native)),
             "f32_holes_xz":json.loads(d.Difference(native).ExportToJson()),
             "f32_excess_m2":area(native.Difference(d)),
             "f32_cutter_overlap_m2":area(native.Intersection(cand)),
             "note":"Not native; only the affected source subdomain. Includes cuts of internal source seams."}}


if __name__=='__main__':print(json.dumps(run(Path(sys.argv[1])),indent=2))
