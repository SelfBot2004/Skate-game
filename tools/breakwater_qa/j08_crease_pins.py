"""Place each true original macro crease on a representable derived cutter pin."""
import itertools,json,math,sys
from fractions import Fraction as F
from pathlib import Path
from j08_macro_source_cut import area,f32,flatten,ogr,poly
from j08_lattice_remainder import union,polygons
from n05_b03_single_face import cdt_wkb
from j08_compact_absorb_screen import audit

def vec(p):return tuple(map(F,p))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def cross(a,b):return a[0]*b[1]-a[1]*b[0]
def plane(f):
 a,b,c=[vec(r) for r in f]
 u,v=sub(b,a),sub(c,a)
 d=cross(u[::2],v[::2])
 x=(u[1]*v[2]-u[2]*v[1])/d
 z=(u[0]*v[1]-u[1]*v[0])/d
 return (x,z,a[1]-x*a[0]-z*a[2])

def edges(loop):return zip(loop,loop[1:]+loop[:1])

def run(q):
 read=lambda k:json.loads((q/f'j08-native-{k}.json').read_text())
 src=read('macro-source')['faces']; pins=read('exact-lattice-selection')['faces']
 cut=read('right-anchor')[0]['candidate_polygons']['coordinates'][0][:-1]
 assert len(read('right-anchor')[0]['candidate_polygons']['coordinates'])==1
 old_geom=[poly(flatten(row['world'])) for row in src]
 old_cut=poly(cut)
 old_faces={r['source_triangle']:poly(flatten(r['world'])) for r in src}
 old_crease={}
 for row in src:
  for a,b in edges(flatten(row['world'])):
   old_crease.setdefault(tuple(sorted((vec(a),vec(b)))),[]).append(row)
 candidates=[]
 _,_,guards,n12,land=audit(footprint_only=True)
 for k,(a,b) in enumerate(edges(list(map(vec,cut)))):
  d=sub(b,a)
  for (s,t), owners in old_crease.items():
   if len(owners)!=2 or plane(owners[0]['world'])==plane(owners[1]['world']):continue
   e=sub(t,s); den=cross(d,e)
   if not den:continue
   u=cross(sub(s,a),e)/den; w=cross(sub(s,a),d)/den
   if not (0<u<1 and 0<w<1):continue
   exact=tuple(x+u*y for x,y in zip(a,d))
   if all(F(f32(float(x)))==x for x in exact):continue
   n=math.gcd(int(e[0]*2**17),int(e[1]*2**15))
   j=round(w*n)
   approx=tuple(x+F(j,n)*y for x,y in zip(s,e))
   assert all(F(f32(float(x)))==x for x in approx)
   brackets=[]
   for ji in (math.floor(w*n),math.ceil(w*n)):
    spot=tuple(x+F(ji,n)*y for x,y in zip(s,e))
    aa=plane(owners[0]["world"]); bb=plane(owners[1]["world"])
    y1=aa[0]*spot[0]+aa[1]*spot[1]+aa[2]
    y2=bb[0]*spot[0]+bb[1]*spot[1]+bb[2]
    brackets.append({"pin":list(map(float,spot)), "shift_m":math.dist(exact,spot),
                      "exact_common_height":y1==y2 and F(f32(float(y1)))==y1,
                      "source_height_gap_mm":abs(float(y1-y2))*1000,
                      "height_round_error_mm":abs(float(F(f32(float(y1)))-y1))*1000})
   def h(abc, p):return abc[0]*p[0]+abc[1]*p[1]+abc[2]
   gap0=h(aa,s)-h(bb,s); gap1=h(aa,t)-h(bb,t)
   exact_xyz=None
   if gap0==gap1==0:
    dy=(h(aa,t)-h(aa,s))*2**26
    if dy.denominator==1:
     xyz_steps=math.gcd(n,int(dy))
     j3=round(w*xyz_steps)
     p3=tuple(x+F(j3,xyz_steps)*y for x,y in zip(s,e))
     p3_brackets=[]
     for j in (math.floor(w*xyz_steps),math.ceil(w*xyz_steps)):
      test=tuple(x+F(j,xyz_steps)*y for x,y in zip(s,e))
      y=h(aa,test); pt=ogr.Geometry(ogr.wkbPoint);pt.AddPoint_2D(*map(float,test))
      if F(f32(float(y)))==y:
       p3_brackets.append({"xz":list(map(float,test)),"y":float(y),"inside_prior_cut":old_cut.Intersects(pt)})
     if F(f32(float(h(aa,p3))))==h(aa,p3):
      exact_xyz={"number_of_exact_xyz_intervals":xyz_steps,
                 "pin":[float(p3[0]),float(h(aa,p3)),float(p3[1])],
                 "shift_m":math.dist(exact,p3),"brackets":p3_brackets}
   candidates.append(dict(edge=k,exact_nearest_xyz=exact_xyz,brackets=brackets,owners=[x['source_triangle'] for x in owners],
                          parameter=float(u),intersect_exact=list(map(str,exact)),crease_divisions=n,
                          pin=list(map(float,approx)),shift_m=math.dist(exact,approx)))
 def report(boundary):
  c=poly(boundary)
  if not c.IsValid():return {"valid":False}
  old_hard=union(poly(t) for t in read('macro-carriageway-emitted')['Carriageway'])
  added=c.Difference(old_cut); lost=old_cut.Difference(c)
  baseline=json.loads((q/'j08-independent-baseline-native.json').read_text())
  def hit(w):
   p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(*w[3][::2]);return added.Intersects(p)
  provisional=union(poly(flatten(t)) for t in pins)
  nominal=[];actual=[];holes=0.;excess=0.;new_tri=[]
  affected=[i for i,f in enumerate(old_geom) if area(f.Intersection(c))]
  desired=union(old_geom[i] for i in affected).Difference(c)
  for i in affected:
   domain=old_geom[i].Difference(c)
   assigned=[poly(flatten(p)) for p in pins if not area(poly(flatten(p)).Difference(domain))]
   compact=domain.Difference(union(assigned)) if assigned else domain
   for comp in polygons(compact):
    for t in polygons(cdt_wkb(comp)):
     pts=t.GetGeometryRef(0).GetPoints()[:-1]
     assert len(pts)==3
     g=poly([tuple(map(f32,v)) for v in pts])
     nominal.append(t)
     if area(g): actual.append(g);new_tri.append((src[i]['source_triangle'],g))
  coupons=[poly(flatten(p)) for p in pins]
  total=coupons+actual
  represented=union(total)
  return dict(valid=True,added_m2=area(added),returned_m2=area(lost),hard_loss_m2=area(old_hard.Intersection(lost)),
    new_guard_overlaps=[k for k,g in guards.items() if k!='N03' and area(g.Intersection(added))],
    actual_n12_clearance_m=c.Distance(n12),land=land.Contains(c),new_protected_rays=sum(hit(w) for w in baseline['floor_state'] if len(w)==5),
    coupons_cut_m2=area(provisional.Intersection(c)),affected_source_faces=len(affected),
    affine_plane_owner_triangles=len(new_tri),collapsed=len(nominal)-len(actual),
    nominal_symdiff_m2=area(desired.SymDifference(union(coupons+nominal))),
    f32_hole_m2=area(desired.Difference(represented)),f32_excess_m2=area(represented.Difference(desired)),
    f32_pair_overlap_m2=sum(area(a.Intersection(b)) for i,a in enumerate(total) for b in total[i+1:]),
    f32_cutter_overlap_m2=area(c.Intersection(represented)),
    f32_cross_plane_triangles=sum(bool(area(g.Difference(old_faces[i]))) for i,g in new_tri))
 paths=[]
 for cutoff in (0,.00005,.001,.025):
  chosen=[r for r in candidates if r['shift_m']<=cutoff]
  boundary=[]
  for i,p in enumerate(cut):
   boundary.append(p)
   boundary.extend(r['pin'] for r in sorted(chosen,key=lambda r:r['parameter']) if r['edge']==i)
  paths.append(dict(max_hinge_shift_m=cutoff,hinge_count=len(chosen),result=report(boundary)))
 near=[p for p in candidates if p["shift_m"]<.00005]
 inward=[]
 for selected in itertools.product(*(r["brackets"] for r in near)):
  boundary=[]
  for i,p in enumerate(cut):
   boundary.append(p)
   boundary.extend(b["pin"] for r,b in sorted(zip(near,selected),key=lambda r:r[0]["parameter"]) if r["edge"]==i)
  result=report(boundary)
  inward.append(dict(choices=list(selected),result=result))
 exact_xyz=[]
 xyz_inward=None
 if all(r["exact_nearest_xyz"] for r in near):
  for mode in ("nearest_exact_xyz","inward_exact_xyz"):
   selection=[]
   for r in near:
    pp=r["exact_nearest_xyz"]
    inside=[v for v in pp["brackets"] if v["inside_prior_cut"]]
    selection.append(inside[0]["xz"] if mode=="inward_exact_xyz" and inside else pp["pin"][::2])
   boundary=[]
   for i,p in enumerate(cut):
    boundary.append(p)
    boundary.extend(b for r,b in sorted(zip(near,selection),key=lambda r:r[0]["parameter"]) if r["edge"]==i)
   exact_xyz.append(dict(mode=mode,pins=selection,result=report(boundary)))
   if mode=="inward_exact_xyz":xyz_inward=poly(boundary)
 cluster_variants=[]
 for start,end in ((31759,31762),(31760,31764),(31760,31765),(31759,31765)):
  ids=[i for i in range(start,end+1) if i in old_faces]
  cluster=union(old_faces[i] for i in ids)
  for mode,source in (("old_boundary",old_cut),("inward_exact_xyz",xyz_inward)):
   if source is None:continue
   updated=source.Difference(cluster)
   if updated.GetGeometryName()!="POLYGON" or updated.GetGeometryCount()!=1:
    cluster_variants.append(dict(mode=mode,returned_source_faces=ids,valid=False,topology=updated.GetGeometryName()))
    continue
   vertices=updated.GetGeometryRef(0).GetPoints()[:-1]
   bad=[n for n,p in enumerate(vertices) if tuple(map(f32,p))!=tuple(p)]
   if bad:
    trials=[]
    if len(bad)==1:
     j=bad[0]; target=vertices[j]
     anchors=sorted({tuple(v[::2]) for f in src for v in f["world"]
                     if math.dist(v[::2],target)<.001 and v[0]==target[0]},
                    key=lambda p:math.dist(p,target))
     for p in anchors:
      new=vertices.copy(); new[j]=p
      new=list(dict.fromkeys(map(tuple,new)))
      if not poly(new).IsValid():continue
      if area(poly(new).Intersection(cluster)):continue
      trials.append(dict(hinge=p, shift_m=math.dist(target,p),result=report(new)))
    cluster_variants.append(dict(mode=mode,returned_source_faces=ids,valid=False,
      nonrepresentable_boundary_count=len(bad), nonrepresentable_xz=[vertices[i] for i in bad],
      alternate_native_boundary_hinges=trials))
    continue
   cluster_variants.append(dict(mode=mode,returned_source_faces=ids,result=report(vertices)))
 return dict(crease_pins=candidates,variants=paths,bracket_variants=inward,
             exact_xyz_variants=exact_xyz,whole_source_cluster_variants=cluster_variants)



if __name__=='__main__':print(json.dumps(run(Path(sys.argv[1])),indent=2))
