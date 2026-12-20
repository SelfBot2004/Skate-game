"""Emit the exact projected candidate with original per-source height lifts."""
import json,sys
from pathlib import Path
from j08_macro_source_cut import area,f32,flatten,ogr,poly,world_float32
from j08_lattice_remainder import union,polygons
from n05_b03_single_face import cdt_wkb,lift

def run(q, corner_json=None):
 read=lambda k:json.loads((q/f'j08-native-{k}.json').read_text())
 corner = json.loads(corner_json.read_text()) if corner_json else read('literal-corner')
 r=corner['residual_boundary_pin_trials'][-1]
 p=r['result']['plane_partitioned']
 assert all(p[k]==0 for k in ('holes_m2','excess_m2','cutter_overlap_m2','pair_overlap_m2','truly_crossing_owners'))
 assert not r['result']['new_reserve_overlap'] and not r['result']['cap_footprint_intersections']
 assert r['result']['all_original_rays_outside_new_area'] and not r['result']['hard_loss_m2']
 boundary=poly(r['boundary'])
 src=read('macro-source')['faces']
 pins=read('exact-lattice-selection')['faces']
 pin_projected=[poly(flatten(t)) for t in pins]
 pin_y={tuple(v[::2]):v[1] for t in pins for v in t}
 assert all(pin_y[tuple(v[::2])]==v[1] for t in pins for v in t)
 original=[];out=[];pin_committed=set()
 def winding(t):return (t[1][0]-t[0][0])*(t[2][2]-t[0][2])-(t[1][2]-t[0][2])*(t[2][0]-t[0][0])
 for row in src:
  old=row['world'];original.append(row['local'])
  g=poly(flatten(old))
  if area(g.Intersection(boundary))==0:
   out.append(row['local'])
   continue
  d=g.Difference(boundary)
  held=[i for i,v in enumerate(pin_projected) if not area(v.Difference(d))]
  without=d.Difference(union(pin_projected[i] for i in held)) if held else d
  for c in polygons(without):
   for t in polygons(cdt_wkb(c)):
    f=[]
    for px,pz in t.GetGeometryRef(0).GetPoints()[:-1]:
     x,z=f32(px),f32(pz)
     y=pin_y.get((x,z),f32(lift(old,x,z)[1]))
     f.append([x,y,z])
    if not winding(f):continue
    if winding(f)*winding(old)<0:f.reverse()
    assert not area(poly(flatten(f)).Difference(g))
    out.append(f)
  for i in held:
   assert i not in pin_committed
   out.append(pins[i]);pin_committed.add(i)
 assert len(pin_committed)==len(pins)
 whole=union(poly(flatten(t)) for t in original)
 baseline=json.loads((q/'j08-independent-baseline-native.json').read_text())
 requests=[]
 for i,w in enumerate(baseline['floor_state']):
  if len(w)!=5 or not w[2].endswith('/MacroFormationCollision'):continue
  g=ogr.Geometry(ogr.wkbPoint);g.AddPoint_2D(*w[3][::2])
  if whole.Intersects(g):
   requests.append({'index':i,'old':w})
 return {"old":original,"new":out,"witnesses":requests}

if __name__=='__main__':print(json.dumps(run(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else None),separators=(",",":")))
