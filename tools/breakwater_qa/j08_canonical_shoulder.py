"""Unify packed road and macro endpoint heights for the two J08 wedges."""
import json,math,sys
from pathlib import Path
from j08_macro_source_cut import area,f32,ogr,poly
from n05_b03_single_face import lift

def run(q, merged=False, compact=None, road_mesh=None):
 read=lambda k:json.loads((q/f'j08-native-{k}.json').read_text())
 model=json.loads(compact.read_text()) if compact else read('plane-compact-input')
 world=json.loads(road_mesh.read_text()) if road_mesh else read('road-mesh-world')
 ref=read('macro-source')['faces']
 wedges=read('road-shoulder-screen')['packed_road_and_macro_endpoint_heights']
 canonical={}
 triangles=[]
 probe=[]
 changes=[]
 def key(v):return (v[0], v[2])
 for tri in wedges:
  xyz=[]
  for p in tri:
   x,z=p['xz']
   literal={v[1] for row in ref for v in row['world'] if key(v)==(x,z)}
   ys=p['macro_y']
   if len(ys)==1: y=ys[0]
   elif len(literal)==1 and next(iter(literal)) in ys:y=next(iter(literal))
   else:raise ValueError(f"Ambiguous macro vertex at {(x,z)}")
   if (x,z) not in canonical:
    changes.append(dict(xz=[x,z], old_road_y=p['original_road_y'], old_macro_y=ys, shared_y=y))
   assert canonical.get((x,z),y)==y
   canonical[x,z]=y
   xyz.append([x,y,z])
  (ax,_,az),(bx,_,bz),(cx,_,cz)=xyz
  if (bx-ax)*(cz-az)-(bz-az)*(cx-ax)<0:xyz.reverse()
  g=poly([[x,z] for x,_,z in xyz]);assert area(g)>0
  triangles.append(xyz)
  found=set()
  for k in range(1,33):
   for j in range(1,33-k):
    u,v=k/33,j/33
    x,z=[f32(xyz[0][i]*(1-u-v)+xyz[1][i]*u+xyz[2][i]*v) for i in (0,2)]
    p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(x,z)
    if g.Contains(p):found.add((x,z))
  ordered=sorted(found)
  assert len(ordered)>=24
  for n in range(24):
   x,z=ordered[n*(len(ordered)-1)//23]
   probe.append(dict(wedge=len(triangles)-1, xyz=[x,f32(lift(xyz,x,z)[1]),z]))
 def move(f):return [[x,canonical.get((x,z),y),z] for x,y,z in f]
 for name,m in world.items():
  if name!="RightFeather":assert all(move(t)==t for t in m)
 before=world['RightFeather']
 retained=[move(t) for t in before]
 assert all([key(x) for x in t]==[key(x) for x in u] for t,u in zip(before,retained))
 y_changed=sum(t!=u for t,u in zip(before,retained))
 macro=[move(t) for t in model['new']]
 assert len(macro)==len(model['new'])
 merge_diag=None
 if merged:
  tiny=triangles[1]
  tiny_keys={key(p) for p in tiny}
  adjacent=[i for i,t in enumerate(retained) if len(tiny_keys&{key(p) for p in t})==2]
  assert len(adjacent)==1
  ix=adjacent[0]
  old=retained[ix]
  shared=tiny_keys&{key(p) for p in old}
  edge=[v for v in tiny if key(v) in shared]
  point=next(v for v in tiny if key(v) not in shared)
  inner=next(v for v in old if key(v) not in shared)
  def forward(f):
   a,b,c=f
   g=(b[0]-a[0])*(c[2]-a[2])-(b[2]-a[2])*(c[0]-a[0])
   assert g!=0
   return f if g>0 else f[::-1]
  joined=[forward([point,inner,v]) for v in edge]
  def xz(t):return poly([key(v) for v in t])
  target=xz(tiny).Union(xz(old))
  actual=xz(joined[0]).Union(xz(joined[1]))
  assert area(target.SymDifference(actual))==0 and area(xz(joined[0]).Intersection(xz(joined[1])))==0
  retained=retained[:ix]+retained[ix+1:]
  triangles=triangles[:1]+joined
  merge_diag={"old_feather_index":ix,"original_areas_m2":[area(xz(old)),area(xz(tiny))],
              "new_areas_m2":[area(xz(t)) for t in joined],"xz_partition_exact":True}
  for w in probe:
   if w["wedge"]==0:continue
   x,_,z=w["xyz"]
   pt=ogr.Geometry(ogr.wkbPoint);pt.AddPoint_2D(x,z)
   hs=[lift(t,x,z)[1] for t in joined if xz(t).Intersects(pt)]
   assert hs
   w["xyz"][1]=f32(hs[0])

 return dict(macro_control=model['old'],macro_regraded=macro,macro_original_witnesses=model['witnesses'],
  right_original_faces=before,right_regraded_faces=retained,wedges=triangles,wedge_probes=probe,
  endpoint_changes=changes,original_macro_faces_regraded=sum(t!=u for t,u in zip(model['new'],macro)),
  original_feather_faces_regraded=y_changed,
  max_road_vertex_adjust_mm=max(abs(s['shared_y']-y)*1000 for s in changes for y in s['old_road_y']),
  merged_diagonal=merge_diag,scope="isolated right feather canonical endpoints; left/terminal returned feather not remeshed")

if __name__=='__main__':
 from argparse import ArgumentParser
 p=ArgumentParser(description=__doc__)
 p.add_argument('qa', type=Path)
 p.add_argument('--merged', action='store_true')
 p.add_argument('--compact', type=Path)
 p.add_argument('--road-mesh', type=Path)
 a=p.parse_args()
 print(json.dumps(run(a.qa, a.merged, a.compact, a.road_mesh),separators=(',',':')))
