"""Pin the J08 shoulder sliver to literal source vertices, not rounded turns."""
import itertools,json,math,sys
from pathlib import Path
from j08_macro_source_cut import area,f32,flatten,ogr,poly
from j08_lattice_remainder import union,polygons
from n05_b03_single_face import cdt_wkb
from j08_compact_absorb_screen import audit

def run(q):
 r=lambda n:json.loads((q/f'j08-native-{n}.json').read_text())
 d=r('cluster-corridor')[0]
 before=[list(p) for p in d['best']['boundary']]
 src={v['source_triangle']:flatten(v['world']) for v in r('macro-source')['faces']}
 a=src[31765][0]
 old={i:poly(f) for i,f in src.items()}
 hard=union(poly(t) for t in r('macro-carriageway-emitted')['Carriageway'])
 _,_,guards,n12,land=audit(footprint_only=True)
 baseline=json.loads((q/'j08-independent-baseline-native.json').read_text())
 original_rays=[]
 for w in baseline['floor_state']:
  if len(w)==5:
   g=ogr.Geometry(ogr.wkbPoint);g.AddPoint_2D(*w[3][::2]);original_rays.append(g)
 caps={}
 for key,(p,yaw,dims) in baseline['cap_state'].items():
  corners=[]
  for corner_x,corner_z in [(-1,-1),(1,-1),(1,1),(-1,1)]:
   x,z=corner_x*dims[0]/2,corner_z*dims[2]/2
   corners.append([p[0]+x*math.cos(yaw)+z*math.sin(yaw),p[2]-x*math.sin(yaw)+z*math.cos(yaw)])
  caps[key]=poly(corners)
 hull=poly(r('right-anchor')[0]['candidate_polygons']['coordinates'][0][:-1])
 pins=[poly(flatten(t)) for t in r('exact-lattice-selection')['faces']]
 pin=union(pins)
 returned=union(old[i] for i in d['restored_old_faces'])
 center=min(range(len(before)),key=lambda i:math.dist(a,before[i]))
 points=sorted({tuple(p) for f in src.values() for p in f if math.dist(p,a)<.02})
 def measure(bl):
  region=poly(bl)
  result={"valid":region.IsValid()}
  if not region.IsValid():return result
  addition=region.Difference(hull); delta=region.SymDifference(hull)
  result.update(new_area_m2=area(addition),
    new_reserve_overlap=[k for k,g in guards.items() if k!="N03" and area(g.Intersection(addition))],
    all_original_rays_outside_new_area=not any(addition.Intersects(p) for p in original_rays),
    cap_footprint_intersections=[k for k,g in caps.items() if delta.Intersects(g)],
    cap_footprint_nearest_delta_m=min(delta.Distance(g) for g in caps.values()),
    actual_n12_clearance_m=region.Distance(n12),on_land=land.Contains(region),
   old_group_recut_m2=area(region.Intersection(returned)),hard_loss_m2=area(hull.Difference(region).Intersection(hard)),
   coupon_cut_m2=area(region.Intersection(pin)))
  if any(result[k]!=0 for k in ("old_group_recut_m2","hard_loss_m2","coupon_cut_m2")) or result["new_reserve_overlap"] or result["cap_footprint_intersections"] or not result["all_original_rays_outside_new_area"] or result["actual_n12_clearance_m"]<.4 or not result["on_land"]:
   return result
  affected=[i for i,g in old.items() if area(g.Intersection(region))]
  desired=union(old[i] for i in affected).Difference(region)
  result["affected_old_faces"]=affected
  def repack(regions):
   emitted=[]
   for g in regions:
    for comp in polygons(g.Difference(pin)):
     for tri in polygons(cdt_wkb(comp)):
      projected=poly([list(map(f32,v)) for v in tri.GetGeometryRef(0).GetPoints()[:-1]])
      if area(projected):emitted.append(projected)
   fused=union(emitted+pins); rows=emitted+pins
   crossing=[]
   for v in emitted:
    owners=[i for i in affected if area(v.Intersection(old[i]))]
    if len(owners)>1:
     crossing.append(dict(owners=owners,vertices_world_f32=v.GetGeometryRef(0).GetPoints()[:-1]))
   return dict(crossings=crossing,hole_xz=json.loads(desired.Difference(fused).ExportToJson()),holes_m2=area(desired.Difference(fused)),excess_m2=area(fused.Difference(desired)),
     cutter_overlap_m2=area(fused.Intersection(region)),
     pair_overlap_m2=sum(area(x.Intersection(y)) for i,x in enumerate(rows) for y in rows[i+1:]),
     truly_crossing_owners=sum(sum(bool(area(v.Intersection(old[i]))) for i in affected)>1 for v in emitted))
  result["shared"]=repack([desired]);result["plane_partitioned"]=repack([old[i].Difference(region) for i in affected])
  return result
 out=[]
 for p in points:
  for mode in ("replace","insert_before","insert_after"):
   q0=before[:]
   if mode=="replace":q0[center]=list(p)
   else:q0.insert(center+int(mode=="insert_after"),list(p))
   result=measure(q0)
   out.append({"mode":mode,"pin_xz":p,"result":result,"boundary":q0 if result.get("shared") else None})
 precise=next(t for t in out if t["mode"]=="replace" and list(t["pin_xz"])==list(a))
 old_term=r('crease-pins')
 inward=next(x for x in old_term["exact_xyz_variants"] if x["mode"]=="inward_exact_xyz")
 params=[x["parameter"] for x in old_term["crease_pins"] if x["shift_m"]<.00005]
 ordered=[v for _,v in sorted(zip(params,inward["pins"]))]
 seam=precise["boundary"]
 termidx=seam.index(r('right-anchor')[0]['candidate_polygons']['coordinates'][0][10])
 coupled=seam[:termidx+1]+ordered+seam[termidx+1:]
 coupled_result=measure(coupled)
 residual=coupled_result["plane_partitioned"]["hole_xz"]
 atoms=residual["coordinates"] if residual["type"]=="MultiPolygon" else [residual["coordinates"]]
 candidate_pins=[]
 for loops in atoms:
  vertices={tuple(p) for p in loops[0][:-1]}
  assert len(vertices)==3
  for i,a0 in enumerate(coupled):
   b0=coupled[(i+1)%len(coupled)]
   if {tuple(a0),tuple(b0)}<=vertices:
    pin_atom=next(iter(vertices-{tuple(a0),tuple(b0)}))
    assert tuple(map(f32,pin_atom))==pin_atom
    candidate_pins.append((i,list(pin_atom)))
    break
 exact_caps=[]
 for n in range(1,len(candidate_pins)+1):
  for selection in itertools.combinations(candidate_pins,n):
   mapping=dict(selection); boundary=[]
   for i,a0 in enumerate(coupled):
    boundary.append(a0)
    if i in mapping:
     boundary.append(mapping[i])
   result=measure(boundary)
   exact_caps.append(dict(pins=selection,boundary=boundary,result=result))
 return {"residual_boundary_pin_trials":exact_caps,"base":measure(before),"baseline_vertex":before[center],"literal_spots":len(points),
    "trials":out,"literal_plus_ordered_xyz":coupled_result,"literal_plus_ordered_xyz_boundary":coupled}


if __name__=='__main__':print(json.dumps(run(Path(sys.argv[1])),indent=2))
