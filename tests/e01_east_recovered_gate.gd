extends SceneTree
const OLD="res://examples/breakwater_r74/BreakwaterR74N04QA.tscn"
const NEW="res://examples/breakwater_r74/BreakwaterR74E01EastRecoveredQA.tscn"
var errs:Array=[]
var checks:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,key:Variant)->void:
 checks+=1
 if not ok:errs.append(key)
func ray(a:Vector3,b:Vector3,ex:Array[RID]=[])->Dictionary:
 return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,ex))
func protected()->Array:
 var found:Array=[]
 for i in range(43):
  for j in range(15):
   var x:float=-3.47+.237*i
   var z:float=-51.22+.203*j
   var h:=ray(Vector3(x,7,z),Vector3(x,-5,z))
   found.append([str(h.collider.name),h.position.y] if not h.is_empty() else [])
 return found
func shape_locks(n:Node)->Dictionary:
 var rows:Dictionary={}
 for body:StaticBody3D in n.find_children("*","StaticBody3D",true,false):
  if str(body.name)=="MacroFormationCollision":continue
  for shape:CollisionShape3D in body.find_children("*","CollisionShape3D",true,false):
   var data:Variant=shape.shape.get_faces() if shape.shape is ConcavePolygonShape3D else shape.shape.size if shape.shape is BoxShape3D else null
   var ctx:=HashingContext.new()
   ctx.start(HashingContext.HASH_SHA256)
   ctx.update(var_to_bytes(data))
   rows[str(n.get_path_to(body))+"#"+str(shape.get_index())]=[shape.global_transform,body.collision_layer,ctx.finish().hex_encode()]
 return rows
func run()->void:
 var prev:Node3D=load(OLD).instantiate()
 root.add_child(prev)
 for i in 8:await physics_frame
 var before:=protected()
 var old_shapes:=shape_locks(prev)
 prev.free()
 var w:Node3D=load(NEW).instantiate()
 root.add_child(w)
 for i in 8:await physics_frame
 var t:Node=w.get_node("R74Terrain")
 var caps:Node=w.get_node("E01EastHolds")
 ck(t.e01_east_installed,"road installed")
 ck(caps.closed_ready,"caps installed")
 if not errs.is_empty():
  print(JSON.stringify({"errors":errs,"cuts":t._e01_east_cuts.size(),"reserves":t._e01_east_reservations.size()}));quit(1);return
 var after:=protected()
 var max_old:=0.
 for i in before.size():
  if not before[i].is_empty() and not after[i].is_empty():
   max_old=maxf(max_old,absf(before[i][1]-after[i][1]))
  ck(before[i].size()==2 and after[i].size()==2 and before[i][0]==after[i][0] and absf(before[i][1]-after[i][1])<=.00010,["RT04",i,before[i],after[i]])
 var new_shapes:=shape_locks(w)
 for key:String in old_shapes:
  var expected:Array=old_shapes[key]
  var actual:Array=new_shapes.get(key,[])
  ck(actual.size()==3 and actual[0].is_equal_approx(expected[0]) and actual[1]==expected[1] and actual[2]==expected[2],["old body",key,expected,actual])
 var max_floor:=0.
 for i in range(186):
  var s:=153.01+.0999*i
  for u:float in [-6.20,-5.72,-5.48,-4.11,-3.59,-1.81,-.21,0.,.21,1.81,3.59,4.11,5.48,5.72,6.20]:
   var p:Vector2=t._e01_east_xz(s,u)
   var y:float=t.e01_east_surface_y(s,u)
   var a:=Vector3(p.x,y+.03,p.y)
   var b:=Vector3(p.x,y-.06,p.y)
   var h:=ray(a,b)
   var owner: String=str(h.collider.get_parent().name) if not h.is_empty() else ""
   ck(owner.begins_with("E01East"),["owner",s,u,owner])
   if not h.is_empty():
    var d:=absf(h.position.y-y)
    max_floor=maxf(max_floor,d)
    ck(d<.0041,["grade",s,u,d])
    var other:=ray(Vector3(p.x,y+.025,p.y),Vector3(p.x,-4,p.y),[h.rid])
    ck(other.is_empty(),["underlay",s,u,str(other.collider.name) if not other.is_empty() else ""])
 for pair:Vector2 in [Vector2(154.41,1.),Vector2(170.09,-1.)]:
  var n:Vector2=t.e01_east_right_at(pair.x)
  var q:=Vector3(-n.y,0,n.x)
  for u:float in [-5.5,-4.1,-3.,-2.,0.,2.,3.,4.1,5.5]:
   var p:Vector2=t._e01_east_xz(pair.x,u)
   var y:float=t.e01_east_surface_y(pair.x,u)
   var base:=Vector3(p.x,y+.46,p.y)
   var h:=ray(base+q*.7,base-q*.7)
   ck(not h.is_empty() and str(h.collider.name).begins_with("E01"),["cap",pair.x,u,str(h.collider.name) if not h.is_empty() else ""])
 ck(w.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro")
 print(JSON.stringify({"checks":checks,"fail":errs.size(),"first":errs.slice(0,5),"last":errs.slice(-12),"max_rt04_drift_mm":1000.*max_old,"max_floor_delta_mm":1000.*max_floor,"retained_shapes":old_shapes.size()}))
 quit(int(not errs.is_empty()))
