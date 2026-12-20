import json,sys,math,itertools
from pathlib import Path
from j08_macro_source_cut import area,f32,flatten,ogr,poly
from j08_lattice_remainder import union,polygons
from n05_b03_single_face import cdt_wkb, lift
from j08_compact_absorb_screen import audit

def main(q):
 def load(k):return json.loads((q/f'j08-native-{k}.json').read_text())
 rows=load('macro-source')['faces']; candidates=load('mouth-reroute')
 base=poly(candidates["selected_boundary_world_f32"])
 basehard=union(poly(t) for t in load('macro-carriageway-emitted')["Carriageway"])
 pin=union(poly(flatten(t)) for t in load('exact-lattice-selection')["faces"])
 hole=ogr.CreateGeometryFromJson(json.dumps(candidates['affected_only_projected_remainder']['f32_holes_xz']))
 _,_,guards,n12,land=audit(footprint_only=True)
 coords=hole.GetGeometryRef(0).GetPoints()[:-1]
 pivot=max(coords,key=lambda p:p[1])
 r=candidates['selected_boundary_world_f32'][len(candidates['selected_boundary_world_f32'])//2:][::-1]
 outputs=[]
 for i,j in itertools.combinations(range(1,7),2):
  tri=poly([r[i],r[j],pivot])
  if not tri.IsValid() or not area(tri):continue
  c=base.Union(tri)
  if area(hole.Difference(c)):continue
  added=c.Difference(base)
  new_guards=[k for k,g in guards.items() if k!='N03' and area(g.Intersection(added))]
  if new_guards or c.Distance(n12)<.4 or not land.Contains(c) or area(c.Intersection(pin)):continue
  floor=json.loads((q/'j08-independent-baseline-native.json').read_text())['floor_state']
  def ray(w):
   p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(*w[3][::2]);return added.Intersects(p)
  if any(ray(w) for w in floor if len(w)==5):continue
  seen=[poly(flatten(f['world'])) for f in rows]
  affected=[g for g in seen if area(g.Intersection(c))]
  d=union(affected).Difference(c)
  if area(pin.Difference(d)):continue
  f32s=[]
  def cap_box(record):
   pos,angle,size=record
   out=[]
   for x,z in ((-1,-1),(1,-1),(1,1),(-1,1)):
    a=x*size[0]*.5;b=z*size[2]*.5
    out.append([pos[0]+math.cos(angle)*a+math.sin(angle)*b,
                pos[2]-math.sin(angle)*a+math.cos(angle)*b])
   return poly(out)
  caps=json.loads((q/'j08-independent-baseline-native.json').read_text())['cap_state']
  guard_px=added
  cap_distance=min((guard_px.Distance(cap_box(row)),name) for name,row in caps.items())
  for g in polygons(d.Difference(pin)):
   for t in polygons(cdt_wkb(g)):
    p=poly([list(map(f32,p)) for p in t.GetGeometryRef(0).GetPoints()[:-1]])
    if area(p):f32s.append(p)
  all_faces=f32s+list(polygons(pin))
  native=union(all_faces)
  pair=sum(area(a.Intersection(b)) for i,a in enumerate(all_faces) for b in all_faces[i+1:])
  cross_counts=[sum(bool(area(f.Intersection(g))) for g in affected) for f in f32s]
  original=[(g,rec["source_triangle"],rec["world"]) for g,rec in zip(seen,rows)]
  fitted=[]
  max_dev=(0.,None)
  discontinuous=0.
  for face in f32s:
   a=[]
   for x,z in face.GetGeometryRef(0).GetPoints()[:-1]:
    p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(x,z)
    hs=[lift(old,x,z)[1] for g,_,old in original if g.Intersects(p)]
    if not hs:
     raise ValueError(f"unowned right-anchor mesh vertex {x,z}")
    discontinuous=max(discontinuous,max(hs)-min(hs))
    a.append([x,f32(hs[0]),z])
   fitted.append(a)
   for g,source_id,old in original:
    for s in polygons(g.Intersection(face)):
     for x,z in s.GetGeometryRef(0).GetPoints()[:-1]:
      d_y=abs(lift(a,x,z)[1]-lift(old,x,z)[1])
      if d_y>max_dev[0]:max_dev=d_y,(source_id,x,z)
  outputs.append(dict(analytical_max_source_plane_delta_mm=max_dev[0]*1000,
   analytical_max_source_plane_delta_at=max_dev[1],
   analytical_source_height_disagreement_at_vertices_mm=discontinuous*1000,
pins=[i,j],added_m2=area(added),right_anchor_xz=list(pivot),
   hard_loss_m2=area(basehard.Intersection(base.Difference(c))),new_reserved_overlap=new_guards,
   prior_n12_m=c.Distance(n12),original_rays_in_added=0,coupons_overlap_m2=area(pin.Intersection(c)),
   repair_cap_footprint_distance_m=cap_distance[0],nearest_original_cap=cap_distance[1],
   triangles_crossing_source_planes=sum(k>1 for k in cross_counts),f32_pair_overlap_m2=pair,
   f32_holes_m2=area(d.Difference(native)),f32_excess_m2=area(native.Difference(d)),
   f32_cutter_overlap_m2=area(native.Intersection(c)),candidate_polygons=json.loads(c.ExportToJson())))
 return outputs
if __name__=='__main__':print(json.dumps(main(Path(sys.argv[1])),indent=2))
