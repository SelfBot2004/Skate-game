extends SceneTree
const OLD="res://examples/breakwater_r74/BreakwaterR74N04QA.tscn"
const NEW="res://examples/breakwater_r74/BreakwaterR74E03CentralRecoveredQA.tscn"
const WEST="res://examples/breakwater_r74/BreakwaterR74E03WestClosedQA.tscn"
const WEST_PROFILE="res://examples/breakwater_r74/terrain/e03_west_closed.gd"
const MID="res://examples/breakwater_r74/BreakwaterR74E03MidClosedQA.tscn"
const MID_PROFILE="res://examples/breakwater_r74/terrain/e03_mid_closed.gd"
var mid_pass := "--mid" in OS.get_cmdline_user_args()
var west_pass := "--west" in OS.get_cmdline_user_args()
var full_walk := west_pass or mid_pass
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
 if full_walk:
  for i in 71:
   for edge:float in ([-122.,-115.,-81.,-77.] if mid_pass else [-141.,-137.,-96.,-92.]):
    var z:=34.3+.61*i if mid_pass else 82.3+.79*i
    var h:=ray(Vector3(edge,7.,z),Vector3(edge,-5.,z))
    found.append([str(h.collider.name),h.position.y] if not h.is_empty() else [])
 for pair:Array in [[Vector2(-81.293,32.845),Vector2(-84.914,26.81)],[Vector2(-87.5,28.75),Vector2(-83.214,34.286)]]:
  var normal:Vector2=(pair[1]-pair[0]).normalized().orthogonal()
  for i in range(17):
   for j in range(15):
    var at:Vector2=pair[0].lerp(pair[1],float(i)/16.)+normal*lerpf(-2.35,2.35,float(j)/14.)
    var h:=ray(Vector3(at.x,7,at.y),Vector3(at.x,-5,at.y))
    found.append([str(h.collider.name),h.position.y] if not h.is_empty() else [])
 for zone:Vector4 in [Vector4(-38.,18.,-30.,26.),Vector4(-76.,33.5,-73.5,42.5),Vector4(-84.,10.5,-47.,12.2)]:
  for i in range(17):
   for j in range(15):
    var x:float=lerpf(zone.x,zone.z,float(i)/16.)
    var z:float=lerpf(zone.y,zone.w,float(j)/14.)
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
 var probe:Node=load(MID_PROFILE if mid_pass else (WEST_PROFILE if west_pass else "res://examples/breakwater_r74/terrain/e03_central_recovered.gd")).new()
 ck(probe._e03_central_prepare(),"source preflight")
 for i in range(363 if mid_pass else (442 if west_pass else 388)):
  var s:=88.26+.10008*i if mid_pass else (26.76+.10029*i if west_pass else 139.01+.0999*i)
  for u:float in ([-6.05,-5.59,-5.31,-4.22,-3.57,-3.44,-1.81,-.21,0.,.21,1.81,3.44,4.11,5.31,5.59,6.05] if full_walk else [-4.22,-4.05,-3.85,-3.57,-3.44,-1.81,-.21,0.,.21,1.81,3.44,4.11,5.31,5.59,6.05]):
   var p:Vector2=probe._e03_central_xz(s,u)
   var a:=Vector3(p.x,7.,p.y)
   var b:=Vector3(p.x,-4.,p.y)
   var h:=ray(a,b)
   ck(not h.is_empty() and str(h.collider.name)=="MacroFormationCollision",["baseline floor",s,u,str(h.collider.name) if not h.is_empty() else ""])
   if not h.is_empty():
    ck(ray(a,b,[h.rid]).is_empty(),["baseline duplicate",s,u])
 probe.free()
 var old_shapes:=shape_locks(prev)
 prev.free()
 var w:Node3D=load(MID if mid_pass else (WEST if west_pass else NEW)).instantiate()
 root.add_child(w)
 for i in 8:await physics_frame
 var t:Node=w.get_node("R74Terrain")
 var caps:Node=w.get_node("E03CentralHolds")
 ck(t.e03_central_installed,"road installed")
 ck(caps.closed_ready,"caps installed")
 if not errs.is_empty():
  print(JSON.stringify({"errors":errs,"cuts":t._e03_central_cuts.size(),"reserves":t._e03_central_reservations.size()}));quit(1);return
 var after:=protected()
 var max_old:=0.
 for i in before.size():
  if not before[i].is_empty() and not after[i].is_empty():
   max_old=maxf(max_old,absf(before[i][1]-after[i][1]))
  ck(before[i].size()==2 and after[i].size()==2 and before[i][0]==after[i][0] and absf(before[i][1]-after[i][1])<=.00010,["PC05_PC33_J20_CV24_W6-B21",i,before[i],after[i]])
 var new_shapes:=shape_locks(w)
 for key:String in old_shapes:
  var expected:Array=old_shapes[key]
  var actual:Array=new_shapes.get(key,[])
  ck(actual.size()==3 and actual[0].is_equal_approx(expected[0]) and actual[1]==expected[1] and actual[2]==expected[2],["old body",key,expected,actual])
 var max_floor:=0.
 for i in range(363 if mid_pass else (442 if west_pass else 388)):
  var s:=88.26+.10008*i if mid_pass else (26.76+.10029*i if west_pass else 139.01+.0999*i)
  for u:float in ([-6.05,-5.59,-5.31,-4.22,-3.57,-3.44,-1.81,-.21,0.,.21,1.81,3.44,4.11,5.31,5.59,6.05] if full_walk else [-4.22,-4.05,-3.85,-3.57,-3.44,-1.81,-.21,0.,.21,1.81,3.44,4.11,5.31,5.59,6.05]):
   var p:Vector2=t._e03_central_xz(s,u)
   var y:float=t.e03_central_surface_y(s,u)
   var a:=Vector3(p.x,y+.03,p.y)
   var b:=Vector3(p.x,y-.06,p.y)
   var h:=ray(a,b)
   var owner: String=str(h.collider.get_parent().name) if not h.is_empty() else ""
   ck(owner.begins_with("E03Central"),["owner",s,u,owner])
   if not h.is_empty():
    var d:=absf(h.position.y-y)
    max_floor=maxf(max_floor,d)
    ck(d<.0041,["grade",s,u,d])
    var other:=ray(Vector3(p.x,y+.025,p.y),Vector3(p.x,-4,p.y),[h.rid])
    ck(other.is_empty(),["underlay",s,u,str(other.collider.name) if not other.is_empty() else ""])
 for pair:Vector2 in ([Vector2(89.66,1.),Vector2(123.09,-1.)] if mid_pass else [Vector2(28.16,1.),Vector2(69.59,-1.)] if west_pass else [Vector2(140.41,1.),Vector2(176.34,-1.)]):
  var n:Vector2=t.e03_central_right_at(pair.x)
  var q:=Vector3(-n.y,0,n.x)
  for u:float in ([-6.05,-5.5,-4.23,-3.,-2.,0.,2.,3.,4.1,5.5,6.05] if full_walk else [-4.23,-4.05,-3.,-2.,0.,2.,3.,4.1,5.5,6.05]):
   var p:Vector2=t._e03_central_xz(pair.x,u)
   var y:float=t.e03_central_surface_y(pair.x,u)
   var base:=Vector3(p.x,y+.46,p.y)
   for d:float in ([-1.,1.] if full_walk else [1.]):
    var h:=ray(base+q*.7*d,base-q*.7*d)
    ck(not h.is_empty() and str(h.collider.name).begins_with("E03"),["cap",pair.x,u,str(h.collider.name) if not h.is_empty() else ""])
 ck(w.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro")
 if full_walk and not OS.get_environment("E03_NATIVE_FOOTPRINT").is_empty():
  var footprint:Dictionary={"formation":[],"asphalt":[],"caps":[]}
  for tag:String in ["formation","asphalt"]:
   for region:String in t.P75_REGIONS:
    if tag=="asphalt" and region!="Carriageway":continue
    var collider:CollisionShape3D=t.get_node("E03Central"+region+"/Collision").get_child(0)
    var verts:PackedVector3Array=collider.shape.get_faces()
    for j:int in range(0,verts.size(),3):
     var tri:Array=[]
     for k:int in 3:
      var p:=collider.to_global(verts[j+k])
      tri.append([p.x,p.z])
     footprint[tag].append(tri)
  for spec:Dictionary in caps.installed.values():
   var cap_points:Array=[]
   for p:Vector2 in spec.footprint:cap_points.append([p.x,p.y])
   footprint.caps.append(cap_points)
  var export_dir:String=OS.get_environment("E03_NATIVE_FOOTPRINT")
  if not export_dir.is_empty():
   var f:=FileAccess.open(export_dir,FileAccess.WRITE)
   ck(f!=null,"opened native footprint output")
   if f!=null:f.store_string(JSON.stringify(footprint))
 print(JSON.stringify({"checks":checks,"fail":errs.size(),"first":errs.slice(0,5),"last":errs.slice(-12),"max_protected_floor_drift_mm":1000.*max_old,"max_floor_delta_mm":1000.*max_floor,"retained_shapes":old_shapes.size()}))
 quit(int(not errs.is_empty()))
