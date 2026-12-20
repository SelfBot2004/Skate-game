"""Offline road-side material and native rim-height ownership audit."""
import json,math,sys
from pathlib import Path
from j08_macro_source_cut import area,f32,flatten,ogr,poly
from j08_lattice_remainder import union,polygons
from n05_b03_single_face import cdt_wkb,lift

LOCKED={"Carriageway","LeftFootway","RightFootway","LeftKerb","RightKerb"}

def run(q, corner, road_json, compact_json):
 read=lambda k:json.loads((q/f'j08-native-{k}.json').read_text())
 original=union(poly(t) for t in read('macro-request')['downstream_cut_quads'])
 revised=poly(json.loads(corner.read_text())['residual_boundary_pin_trials'][-1]['boundary'])
 road=json.loads(road_json.read_text())
 macro=json.loads(compact_json.read_text())['new']
 o=original.Difference(revised);g=revised.Difference(original)
 part={}
 vertices={}
 macro_vertices={}
 for f in macro:
  for x,y,z in f:macro_vertices.setdefault((x,z),set()).add(y)
 for name,rows in road.items():
  polys=union(poly(flatten(t)) for t in rows)
  part[name]={"triangles":len(rows),"removed_by_new_cut_m2":area(o.Intersection(polys)),
     "overlap_added_wedge_m2":area(g.Intersection(polys)),"original_locked_part":name in LOCKED}
  for tri in rows:
   for x,y,z in tri:vertices.setdefault((x,z),set()).add(y)
 assert all(not v["removed_by_new_cut_m2"] for v in part.values() if v["original_locked_part"])
 additions=[];heights=[]
 for cell in polygons(g):
  for dt in polygons(cdt_wkb(cell)):
   pts=dt.GetGeometryRef(0).GetPoints()[:-1]
   projected=poly([list(map(f32,p)) for p in pts])
   if not area(projected):continue
   additions.append(projected)
   tri=[]
   for px,pz in pts:
    x,z=f32(px),f32(pz)
    my=sorted(macro_vertices.get((x,z),[])); ry=sorted(vertices.get((x,z),[]))
    common=sorted(set(my).intersection(ry))
    tri.append({"xz":[x,z],"original_road_y":ry,"macro_y":my,"exact_common_y":common})
   heights.append(tri)
 candidate=union(additions)
 return dict(removed_m2=area(o),added_m2=area(g),parts=part,
   added_wedge_candidate_triangles=len(additions),
   added_wedge_candidate_f32_gap_m2=area(g.Difference(candidate)),
   added_wedge_candidate_f32_excess_m2=area(candidate.Difference(g)),
   packed_road_and_macro_endpoint_heights=heights,
   scope="offline road counterpart screen; not an installed or watertight road mesh")

if __name__=='__main__':print(json.dumps(run(*map(Path,sys.argv[1:])),indent=2))
