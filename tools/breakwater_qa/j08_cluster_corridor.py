"""Native-vertex detour around the shoulder-only macro faces 31760–31764."""
import itertools,json,sys,math
from pathlib import Path
from j08_macro_source_cut import area,f32,flatten,ogr,poly
from j08_lattice_remainder import union,polygons
from n05_b03_single_face import cdt_wkb
from j08_compact_absorb_screen import audit

def run(q):
 r=lambda n:json.loads((q/f'j08-native-{n}.json').read_text())
 source={v['source_triangle']:flatten(v['world']) for v in r('macro-source')['faces']}
 hard=union(poly(t) for t in r('macro-carriageway-emitted')['Carriageway'])
 base=r('right-anchor')[0]['candidate_polygons']['coordinates'][0][:-1]
 cutter=poly(base)
 coupons=union(poly(flatten(t)) for t in r('exact-lattice-selection')['faces'])
 _,_,guards,n12,land=audit(footprint_only=True)
 specs=[list(range(31760,31765)),list(range(31761,31765)),list(range(31760,31764)),list(range(31762,31765))]
 best=[]
 quads=r("macro-request")["downstream_cut_quads"]
 guides=[(t[1],t[0]) for t in quads]
 for ids in specs:
  owned=union(poly(source[i]) for i in ids)
  assert area(owned.Intersection(hard))==0
  vertices=sorted({tuple(p) for i in ids for p in source[i]},key=lambda p:(-p[0],p[1]))
  variants=[]; seen=set(); checked=0; valid=0
  rejects={"invalid_topology":0,"cuts_restored_old":0,"expands_existing_cut":0,"hard_reserve_or_coupon":0}
  for a in range(14,19):
   for b in range(21,25):
    chain=[p for p in vertices if base[b][0]<=p[0]<=base[a][0]]
    for size in range(0,len(chain)+1):
     for chosen in itertools.combinations(chain,size):
      loop=[*base[:a+1],*chosen,*base[b:]]
      compact=list(dict.fromkeys(map(tuple,loop)));k=tuple(compact)
      if k in seen:continue
      seen.add(k);checked+=1
      shape=poly(compact)
      if not shape.IsValid(): rejects["invalid_topology"]+=1; continue
      if area(shape.Intersection(owned)): rejects["cuts_restored_old"]+=1; continue
      if area(shape.Difference(cutter)): rejects["expands_existing_cut"]+=1; continue
      lost=area(cutter.Difference(shape).Intersection(hard))
      if lost or not land.Contains(shape) or shape.Distance(n12)<.4 or area(coupons.Intersection(shape)):rejects["hard_reserve_or_coupon"]+=1;continue
      valid+=1
      variants.append(dict(start=a,end=b,path=list(chosen),boundary=list(compact),removed_m2=area(cutter.Difference(shape))))
  for lo,hi,offset in itertools.product(range(14,19),range(21,25),(.005,.010,.020,.035,.05,.08,.12,.18,.25)):
   route=[]
   for i,p in enumerate(base):
    if not lo<i<hi:
     route.append(p);continue
    l,opposite=min(guides,key=lambda g:math.dist(g[0],p))
    dx,dz=(opposite[0]-l[0],opposite[1]-l[1]); n=math.hypot(dx,dz)
    gain=min(1,(i-lo)/2,(hi-i)/2)
    route.append([f32(p[0]+offset*gain*dx/n),f32(p[1]+offset*gain*dz/n)])
   shape=poly(route)
   checked+=1
   if not shape.IsValid(): rejects["invalid_topology"]+=1; continue
   if area(shape.Intersection(owned)): rejects["cuts_restored_old"]+=1; continue
   if area(shape.Difference(cutter)): rejects["expands_existing_cut"]+=1; continue
   if area(cutter.Difference(shape).Intersection(hard)) or not land.Contains(shape) or shape.Distance(n12)<.4 or area(coupons.Intersection(shape)):
    rejects["hard_reserve_or_coupon"]+=1;continue
   valid+=1
   variants.append(dict(start=lo,end=hi,offset_m=offset,boundary=route,removed_m2=area(cutter.Difference(shape))))
  row=dict(restored_old_faces=ids,complete_exact_paths_tested=checked,valid_count=valid,rejections=rejects)
  if variants:
   by_reduction=min(variants,key=lambda d:d['removed_m2'])
   assert all(f32(v)==v for p in by_reduction['boundary'] for v in p)
   row.update(best=by_reduction)
  best.append(row)
 def verify(selected):
  shape=poly(selected)
  hit=[(i,poly(t)) for i,t in source.items() if area(poly(t).Intersection(shape))]
  desired=union(g for _,g in hit).Difference(shape)
  held=[poly(flatten(t)) for t in r('exact-lattice-selection')['faces']]
  global_nominal=[]; global_native=[]
  per_nominal=[]; per_native=[]; per_outside=0
  for g in polygons(desired.Difference(coupons)):
   for tri in polygons(cdt_wkb(g)):
    global_nominal.append(tri)
    p=poly([list(map(f32,v)) for v in tri.GetGeometryRef(0).GetPoints()[:-1]])
    if area(p):global_native.append(p)
  for _,g in hit:
   for component in polygons(g.Difference(shape).Difference(coupons)):
    for tri in polygons(cdt_wkb(component)):
     per_nominal.append(tri)
     p=poly([list(map(f32,v)) for v in tri.GetGeometryRef(0).GetPoints()[:-1]])
     if area(p):
      per_native.append(p)
      per_outside+=int(bool(area(p.Difference(g))))
  def audit_partition(nominal,raw):
   rep=union(held+raw)
   pg=held+raw
   return dict(triangles=len(raw),nominal_symdiff_m2=area(desired.SymDifference(union(held+nominal))),
    f32_holes_m2=area(desired.Difference(rep)),f32_excess_m2=area(rep.Difference(desired)),
    f32_excess_xz=json.loads(rep.Difference(desired).ExportToJson()),
    f32_pair_overlap_m2=sum(area(a.Intersection(b)) for i,a in enumerate(pg) for b in pg[i+1:]),
    f32_cutter_overlap_m2=area(rep.Intersection(shape)))
  shared=audit_partition(global_nominal,global_native)
  shared['triangles_crossing_original_planes']=sum(sum(bool(area(v.Intersection(g))) for _,g in hit)>1 for v in global_native)
  per=audit_partition(per_nominal,per_native)
  per['source_plane_outside_triangles']=per_outside
  return dict(affected_old_source_triangles=[i for i,_ in hit],
              shared=shared,per_source=per,cutter_added_m2=area(shape.Difference(cutter)),
              hard_deleted_m2=area(hard.Intersection(cutter.Difference(shape))))
 if best[0].get('best'):
  chosen=best[0]['best']['boundary']
  best[0]['full_projected_audit']=verify(chosen)
  previous=r('crease-pins')
  mode=next(a for a in previous['exact_xyz_variants'] if a['mode']=='inward_exact_xyz')
  i=next(i for i,v in enumerate(chosen) if list(v)==list(base[10]))
  assert list(chosen[i+1])==list(base[11])
  terminal=[x for x in previous["crease_pins"] if x["shift_m"]<.00005]
  ordered=[v for r,v in sorted(zip(terminal,mode["pins"]),key=lambda item:item[0]["parameter"])]
  alternative=chosen[:i+1]+ordered+chosen[i+1:]
  shape=poly(alternative)
  if shape.IsValid() and area(shape.Difference(cutter))==0 and not area(cutter.Difference(shape).Intersection(hard)):
   best[0]['terminal_inward_xyz_same_guards']=verify(alternative)

 return best

if __name__=='__main__':print(json.dumps(run(Path(sys.argv[1])),indent=2))
