extends SceneTree
const OLD="res://examples/breakwater_r74/BreakwaterR74N04QA.tscn"
const NEW="res://examples/breakwater_r74/BreakwaterR74E05WestRecoveredQA.tscn"
const EAST="res://examples/breakwater_r74/BreakwaterR74E05EastClosedQA.tscn"
var east_pass := "--east" in OS.get_cmdline_user_args()
const N08="res://examples/breakwater_r74/BreakwaterR74N08SouthClosedQA.tscn"
const N08_LOW="res://examples/breakwater_r74/BreakwaterR74N08LowerClosedQA.tscn"
var low_pass := "--n08-lower" in OS.get_cmdline_user_args()
const N08_JOIN="res://examples/breakwater_r74/BreakwaterR74N08JoinTrialQA.tscn"
var join_pass := "--n08-join" in OS.get_cmdline_user_args()
var n08_pass := "--n08" in OS.get_cmdline_user_args() or low_pass or join_pass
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
 for zone:Vector4 in [Vector4(-88.,64.,-81.,74.5),Vector4(-108.,77.,-101.5,83.),Vector4(-70.,87.,-63.,95.)]+([Vector4(4.,85.,9.5,92.),Vector4(15.,78.,47.,82.),Vector4(15.,110.,47.,118.)] if east_pass else [])+([Vector4(-145.25,193.74,-144.75,194.24),Vector4(-157.25,223.74,-156.75,224.24),Vector4(-155.,228.,-147.,232.),Vector4(-142.,222.5,-136.,235.5)]+([Vector4(-157.,163.3,-155.8,164.4),Vector4(-153.,198.,-148.,220.)] if low_pass else []) if n08_pass else []):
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
 var old_shapes:=shape_locks(prev)
 prev.free()
 var w:Node3D=load(N08_JOIN if join_pass else (N08_LOW if low_pass else N08) if n08_pass else (EAST if east_pass else NEW)).instantiate()
 root.add_child(w)
 for i in 8:await physics_frame
 var t:Node=w.get_node("R74Terrain")
 var caps:Node=w.get_node("N08OuterHolds" if join_pass else "E05WestHolds")
 var prefix: String = "N08JoinTrial" if join_pass else ("N08Lower" if low_pass else "N08South") if n08_pass else "E05West"
 ck(t.n08_lower_installed if low_pass else t.n08_south_installed if n08_pass else t.e05_west_installed,"road installed")
 ck(caps.closed_ready,"caps installed")
 if not errs.is_empty():
  print(JSON.stringify({"errors":errs,"cuts":t._e05_west_cuts.size(),"reserves":t._e05_west_reservations.size()}));quit(1);return
 var after:=protected()
 var max_old:=0.
 for i in before.size():
  if not before[i].is_empty() and not after[i].is_empty():
   max_old=maxf(max_old,absf(before[i][1]-after[i][1]))
  ck(before[i].size()==2 and after[i].size()==2 and before[i][0]==after[i][0] and absf(before[i][1]-after[i][1])<=.00010,["RT18_J19_PC18",i,before[i],after[i]])
 var new_shapes:=shape_locks(w)
 for key:String in old_shapes:
  var expected:Array=old_shapes[key]
  var actual:Array=new_shapes.get(key,[])
  ck(actual.size()==3 and actual[0].is_equal_approx(expected[0]) and actual[1]==expected[1] and actual[2]==expected[2],["old body",key,expected,actual])
 var max_floor:=0.
 for i in range(570 if join_pass else 270 if low_pass else 273 if n08_pass else (358 if east_pass else 180)):
  var s:=16.51+.1000*i if (low_pass or join_pass) else 46.26+.1000*i if n08_pass else (120.76+.10008*i if east_pass else 11.01+.0999*i)
  for u:float in [-6.05,-5.59,-5.31,-4.11,-3.44,-1.81,-.21,0.,.21,1.81,3.44,4.11,5.31,5.59,6.05]:
   if join_pass and u < -float(t._e05_east_cut(s))+.01:continue
   var p:Vector2=t._e05_west_xz(s,u)
   var y:float=t.e05_west_surface_y(s,u)
   var a:=Vector3(p.x,y+.03,p.y)
   var b:=Vector3(p.x,y-.06,p.y)
   var h:=ray(a,b)
   var owner: String=str(h.collider.get_parent().name) if not h.is_empty() else ""
   ck(owner.begins_with(prefix),["owner",s,u,owner])
   if not h.is_empty():
    var d:=absf(h.position.y-y)
    max_floor=maxf(max_floor,d)
    ck(d<.0041,["grade",s,u,d])
    var other:=ray(Vector3(p.x,y+.025,p.y),Vector3(p.x,-4,p.y),[h.rid])
    ck(other.is_empty(),["underlay",s,u,str(other.collider.name) if not other.is_empty() else ""])
 for pair:Vector2 in ([Vector2(17.91,1.),Vector2(72.09,-1.)] if join_pass else [Vector2(17.91,1.),Vector2(42.09,-1.)] if low_pass else [Vector2(47.66,1.),Vector2(72.09,-1.)] if n08_pass else [Vector2(122.16,1.),Vector2(155.09,-1.)] if east_pass else [Vector2(12.41,1.),Vector2(27.59,-1.)]):
  var n:Vector2=t.e05_west_right_at(pair.x)
  var q:=Vector3(-n.y,0,n.x)
  for u:float in ([-6.05,-5.5,-4.1,-3.,-2.,0.,2.,3.,4.1,5.5,6.05] if (east_pass or n08_pass) else [-5.5,-4.1,-3.,-2.,0.,2.,3.,4.1,5.5]):
   var p:Vector2=t._e05_west_xz(pair.x,u)
   var y:float=t.e05_west_surface_y(pair.x,u)
   var base:=Vector3(p.x,y+.46,p.y)
   for d:float in ([-1.,1.] if (east_pass or n08_pass) else [1.]):
    var h:=ray(base+q*.7*d,base-q*.7*d)
    ck(not h.is_empty() and str(h.collider.name).begins_with("N08" if n08_pass else "E05"),["cap",pair.x,u,str(h.collider.name) if not h.is_empty() else ""])
 if join_pass:
  ck(caps.installed.size()==2,"only outer holds")
  for s:float in [42.09,42.25,43.,45.004,47.5,47.66]:
   var nn:Vector2=t.e05_west_right_at(s)
   var f:=Vector3(-nn.y,0,nn.x)
   for u:float in [-3.1,0.,3.1,4.4]:
    var pos:Vector2=t._e05_west_xz(s,u)
    var q:=Vector3(pos.x,t.e05_west_surface_y(s,u)+.46,pos.y)
    ck(ray(q+f*.60,q-f*.60).is_empty(),["no internal wall",s,u])
    var hit:=ray(q,q-Vector3(0,1,0))
    var expected:="RightFootway" if u>3.5 else "Carriageway"
    ck(not hit.is_empty() and str(hit.collider.get_parent().name)==prefix+expected,["portal surface",s,u])
 ck(w.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro")
 if (east_pass or n08_pass) and not OS.get_environment("E05_NATIVE_FOOTPRINT").is_empty():
  var footprint:Dictionary={"formation":[],"asphalt":[],"caps":[]}
  for tag:String in ["formation","asphalt"]:
   for region:String in t.P75_REGIONS:
    if tag=="asphalt" and region!="Carriageway":continue
    var collider:CollisionShape3D=t.get_node(prefix+region+"/Collision").get_child(0)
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
  var export_dir:String=OS.get_environment("E05_NATIVE_FOOTPRINT")
  if not export_dir.is_empty():
   var f:=FileAccess.open(export_dir,FileAccess.WRITE)
   ck(f!=null,"opened native footprint output")
   if f!=null:f.store_string(JSON.stringify(footprint))
 print(JSON.stringify({"checks":checks,"fail":errs.size(),"first":errs.slice(0,5),"last":errs.slice(-12),"max_protected_floor_drift_mm":1000.*max_old,"max_floor_delta_mm":1000.*max_floor,"retained_shapes":old_shapes.size()}))
 quit(int(not errs.is_empty()))
