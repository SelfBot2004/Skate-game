extends SceneTree
const DOC="res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"
var src:Array
func _initialize()->void:
 run.call_deferred()
func axis(s:float)->Vector2:
 for i in range(1,src.size()):
  var a:Array=src[i-1]
  var b:Array=src[i]
  if s<=float(b[0]):
   var d:=float(b[0])-float(a[0])
   var t:=clampf((s-float(a[0]))/d,0.,1.)
   var p:=Vector2(a[1],a[2])
   var q:=Vector2(b[1],b[2])
   var l:Array=src[maxi(0,i-2)]
   var r:Array=src[mini(i+1,src.size()-1)]
   var v0:Vector2=(q-Vector2(l[1],l[2]))*d/(float(b[0])-float(l[0]))
   var v1:Vector2=(Vector2(r[1],r[2])-p)*d/(float(r[0])-float(a[0]))
   return (2.*t*t*t-3.*t*t+1.)*p+(t*t*t-2.*t*t+t)*v0+(-2.*t*t*t+3.*t*t)*q+(t*t*t-t*t)*v1
 return Vector2.ZERO
func run()->void:
 var doc:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DOC))
 for row:Dictionary in doc.road_profiles:
  if row.id=="E01":src=row.stations_m_x_z_y
 if src.size()<2 or float(src.back()[0])<172.:
  quit(2);return
 var scene:=load("res://examples/breakwater_r74/BreakwaterR74N04QA.tscn") as PackedScene
 var world:=scene.instantiate()
 root.add_child(world)
 for i in 8:await physics_frame
 var n:=0
 var bad:=[]
 var space:=root.world_3d.direct_space_state
 var inventory:={}
 for i in range(186):
  var s:=153.+.1*i
  var tangent:=(axis(s+.12)-axis(s-.12)).normalized()
  for u:float in [-6.26,-5.95,-5.61,-4.71,-3.81,-3.65,-1.825,0.,1.825,3.65,3.81,4.71,5.61,5.95,6.26]:
   var p:=axis(s)+Vector2(-tangent.y,tangent.x)*u
   var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,9,p.y),Vector3(p.x,-6,p.y),1)
   var h:=space.intersect_ray(q)
   var label:="NO_HIT" if h.is_empty() else str(h.collider.name)
   n+=1
   inventory[label]=int(inventory.get(label,0))+1
   if label!="MacroFormationCollision":bad.append([s,u,label]);continue
   q.exclude=[h.rid]
   var extra:=space.intersect_ray(q)
   if not extra.is_empty():bad.append([s,u,str(extra.collider.name)])
 var macros:=world.find_children("MacroFormationCollision","StaticBody3D",true,false).size()
 print(JSON.stringify({"scene":scene.resource_path,"samples":n,"native_macro_owner_count":macros,"first_hits":inventory,"conflicts":bad.slice(0,20),"conflict_count":bad.size()}))
 quit(int(not bad.is_empty() or macros!=1))
