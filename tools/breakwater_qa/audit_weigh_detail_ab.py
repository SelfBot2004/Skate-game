#!/usr/bin/python3
"""Independent native A/B detail scope. JSON exports contain actual Godot AABB and physics hits."""
import argparse, collections, json, math
p=argparse.ArgumentParser()
p.add_argument("baseline");p.add_argument("candidate");p.add_argument("scopes")
arg=p.parse_args()
a,b=(json.load(open(n)) for n in [arg.baseline,arg.candidate])
rules=json.load(open(arg.scopes))
fail=[]; assertions=0
def ck(ok,msg):
 global assertions
 assertions+=1
 if not ok:fail.append(msg)
def delta(category):
 A=collections.Counter(e["digest"] for e in a[category]);B=collections.Counter(e["digest"] for e in b[category])
 rem=A-B;add=B-A
 def pick(data, remaining):
  out=[]
  for row in data[category]:
   k=row["digest"]
   if remaining[k]:
    out.append(row);remaining[k]-=1
  return out
 return pick(a,rem),pick(b,add)
def contains(out,inside,eps=.0001):
 return all(out[0][i]-eps<=inside[0][i]<=inside[1][i]<=out[1][i]+eps for i in range(3))
def in_xz(p,box):
 return all(box[0][i]-.0001<=p[j]<=box[1][i]+.0001 for j,i in enumerate((0,2)))
def combine(items):
 return [[fn(q[j][k] for q in items) for k in range(3)] for j,fn in enumerate((min,max))]
gone,added=delta("colliders")
ck(not gone,["original native static shapes were removed or rewritten",gone[:15]])
collider_allowed=[]
for each in added:
 name=each["path"]
 known=[r for r in rules["collision"] if name.startswith(r["path"])]
 ck(len(known)==1,["one independently scoped collision prefix",name])
 if len(known)!=1:continue
 ck(bool(each["bounds"]),["new body exposes bounded physics shape",name])
 for box in each["bounds"]:
  ck(contains(known[0]["bbox"],box),["collision remains in equipment zone",name,box,known[0]["bbox"]])
  collider_allowed.append((name,box))
ck(sum(e["path"].endswith("MacroFormationCollision") for e in a["colliders"])==1==sum(e["path"].endswith("MacroFormationCollision") for e in b["colliders"]),
   "exactly one macro collider in both scenes")
v_gone,v_added=delta("visuals")
for gone in v_gone:
 ck(any(gone["path"].startswith(x) for x in rules["permitted_removed_visual_prefixes"]),["replace only explicit existing visual parts",gone["path"]])
area_by_rule=collections.defaultdict(list)
for each in v_added:
 name=each["path"]
 known=[r for r in rules["visual"] if name.startswith(r["path"])]
 ck(len(known)==1,["one independently scoped visual prefix",name])
 if len(known)!=1:continue
 rule=known[0]
 ck(contains(rule["bbox"],each["bounds"]),["actual visible AABB lies in assigned cuboid",name,each["bounds"],rule["bbox"]])
 area_by_rule[rule["path"]].append(each["bounds"])
for r in rules["visual"]:
 ck(not r.get("required",True) or bool(area_by_rule[r["path"]]),["expected visual group has runtime imported geometry",r["path"]])

total_n=outside_n=peeled=0
all_new_names={e['path'] for e in added}
ck(len(a["rays"])==len(b["rays"]),"same exact sampled density")
for (p1,r1),(p2,r2) in zip(a["rays"],b["rays"]):
 total_n+=1
 ck(p1==p2,"same comparison columns")
 filtered=[]
 did=False
 for h in r2:
  if h[0] not in all_new_names:
   filtered.append(h)
  else:
   did=True
   ck(any(n==h[0] and in_xz(p2,q) and q[0][1]-.001<=h[1]<=q[1][1]+.001 for n,q in collider_allowed),["new native ray hit must belong to actual independently scoped AABB",p2,h])
 if did:peeled+=1
 else:outside_n+=1
 ck(r1==filtered,["exact inherited physics layer and floor retained",p1,r1,filtered])

print(json.dumps({"checks":assertions,"failed":len(fail),"problems":fail[:60],"removed_mesh_count":len(v_gone),
 "added_mesh_count":len(v_added),"retained_collider_instances":len(a["colliders"]),"candidate_body_instances":len(b["colliders"]),
 "new_colliders":[[e["path"],e["bounds"]] for e in added],"old_collision_columns_exact":total_n,
 "unpeeled_columns":outside_n,"columns_with_expected_new_solid":peeled,
 "mesh_bounds_by_scope":{k:{"count":len(v),"bbox":combine(v)} for k,v in area_by_rule.items()}},indent=2))
raise SystemExit(bool(fail))
