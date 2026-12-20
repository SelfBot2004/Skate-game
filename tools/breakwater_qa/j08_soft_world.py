"""Lift exact projected soft feather using literal locked and proved macro rim heights."""
import json,sys
from pathlib import Path
from j08_macro_source_cut import area,f32,ogr,poly
from j08_canonical_shoulder import run as right_run
from j08_plane_compact import run as macro_run
from n05_b03_single_face import lift

def run(q, compact=None, road_mesh=None, upstream=None, corner_json=None):
 read=lambda n:json.loads((q/f"j08-native-{n}.json").read_text())
 projected=read("soft-packed-row")
 assert all(projected[f]==0 for f in ("f32_soft_missing_m2","f32_soft_excess_m2","f32_soft_intersection_released_macro_m2",
   "f32_soft_existing_road_overlap_m2","f32_soft_pair_overlap_m2"))
 hard=json.loads(road_mesh.read_text()) if road_mesh else read("road-mesh-world")
 detail=right_run(q,merged=True,compact=compact,road_mesh=road_mesh)
 # Reuse exact tested macro ordering at source33071 replacement 0.
 macro=detail["macro_regraded"]
 f=macro[49];macro[49]=f[1:]+f[:1]
 locked=[tri for k in ("Carriageway","LeftKerb","RightKerb","LeftFootway","RightFootway") for tri in hard[k]]
 # This is a mutable RightFeather/old TieInCaps node, never a hard road node.
 changed=(-82.6573486328125,331.096435546875)
 old_y,new_y=.186759814620018,.1867598444223404
 assert not any((x,z)==changed for t in locked for x,y,z in t)
 right=detail["right_regraded_faces"]
 adjustments=[]
 for i,t in enumerate(right):
  for j,(x,y,z) in enumerate(t):
   if (x,z)==changed:
    assert y==old_y
    t[j]=[x,new_y,z];adjustments.append([i,j])
 assert len(adjustments)==2
 shoulder=right+detail["wedges"]
 def values(tr):
  out={}
  for t in tr:
   for x,y,z in t:out.setdefault((x,z),set()).add(y)
  return out
 lm=values(locked+shoulder)
 mm=values(macro)
 row={tuple(p["xz"]):set(p["packed_source_y"]) for p in read("station-seam-row")["native"]}
 raw=values(hard["LeftFeather"]+hard["TieInCaps"])
 soft=[];probe=[];ambiguities=[];unknown=[]
 for tri in projected["soft_world_xz"]:
  xyz=[]
  for x,z in tri:
   p=(x,z); references={k:m[p] for k,m in (("packed_row",row),("locked",lm),("macro",mm)) if p in m}
   common=set.intersection(*references.values()) if references else set()
   if not common and references:
    ambiguities.append({"xz":p,"choices":{k:sorted(v) for k,v in references.items()}})
    continue
   if common:y=min(common)
   elif len(raw.get(p,set()))==1:y=next(iter(raw[p]))
   else:
    pt=ogr.Geometry(ogr.wkbPoint);pt.AddPoint_2D(x,z)
    supports=[t for t in hard["LeftFeather"]+hard["TieInCaps"] if poly([[a,c] for a,_,c in t]).Intersects(pt)]
    if len(supports)!=1:
     unknown.append({"xz":p,"old_feather_y":sorted(raw.get(p,set())),"source_supports":len(supports)})
     continue
    y=f32(lift(supports[0],x,z)[1])
   xyz.append([x,y,z])
  if len(xyz)!=3:continue
  a,b,c=xyz
  if (b[0]-a[0])*(c[2]-a[2])-(b[2]-a[2])*(c[0]-a[0])<0:xyz.reverse()
  g=poly([[x,z] for x,_,z in xyz])
  assert area(g)>0
  available=[]
  for d in (4,8,16):
   for j in range(1,d):
    for k in range(1,d-j):
     u,v=j/d,k/d
     p=[f32(xyz[0][n]*(1-u-v)+xyz[1][n]*u+xyz[2][n]*v) for n in (0,2)]
     xz=ogr.Geometry(ogr.wkbPoint);xz.AddPoint_2D(*p)
     if g.Contains(xz) and p not in available:available.append(p)
  for x,z in available[:8]:
   probe.append({"tri":len(soft),"xyz":[x,f32(lift(xyz,x,z)[1]),z]})
  soft.append(xyz)
 full=None
 if upstream is not None:
  full=macro_run(q,corner_json,splice=True)
  i=0
  full["declared_cyclic_change"]={"source_ordinal":33071,"source_subtriangle":0,"installed_ordinal":33087}
  for source in full["source_faces"]:
   rec=full["replacements"].get(source["source_triangle"])
   if rec is None:
    assert macro[i]==source["local"]
    i+=1
    continue
   n=len(rec["replacement"])
   for old,new in zip(rec["replacement"],macro[i:i+n]):
    assert [[x,z] for x,y,z in old] in [[[x,z] for x,y,z in new[f:]+new[:f]] for f in range(3)]
   rec["replacement"]=macro[i:i+n]
   i+=n
  assert i==len(macro)
  full["upstream"]=json.loads(upstream.read_text())
  full["downstream"]={k:hard[k] for k in ("Carriageway","LeftKerb","RightKerb","LeftFootway","RightFootway")}
  full["downstream"]["RightFeather"]=right+detail["wedges"]
  full["downstream"]["LeftFeather"]=soft
  full["downstream"]["TieInCaps"]=[]
  for k,rec in full["upstream"].items():
   assert rec["original"]==rec["retained"] or k=="TieInCaps",k
 if full is not None: return {"full":full,**result(projected,soft,probe,macro,locked,right,detail,changed,old_y,new_y,adjustments,ambiguities,unknown)}
 return result(projected,soft,probe,macro,locked,right,detail,changed,old_y,new_y,adjustments,ambiguities,unknown)

def result(projected,soft,probe,macro,locked,right,detail,changed,old_y,new_y,adjustments,ambiguities,unknown):
 return {"wanted_soft_triangles":len(projected["soft_world_xz"]),"soft":soft,"soft_probes":probe,
  "macro":macro,"locked":locked,"right":detail["right_regraded_faces"],"wedges":detail["wedges"],
  "right_probes":detail["wedge_probes"],"macro_witnesses":detail["macro_original_witnesses"],
  "mutable_right_boundary_node":dict(xz=changed,old_y=old_y,new_y=new_y,faces=adjustments),"ambiguous_boundary_y":ambiguities,"unknown_boundary_y":unknown}

if __name__=='__main__':
 from argparse import ArgumentParser
 p=ArgumentParser(description=__doc__)
 p.add_argument('qa', type=Path)
 p.add_argument('--compact', type=Path)
 p.add_argument('--road-mesh', type=Path)
 p.add_argument('--upstream', type=Path, help='emit full held load using the separately captured upstream road arrays')
 p.add_argument('--corner-json', type=Path)
 a=p.parse_args()
 print(json.dumps(run(a.qa,a.compact,a.road_mesh,a.upstream,a.corner_json),separators=(",",":")))
