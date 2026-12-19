extends SceneTree
const OLD="res://examples/breakwater_r74/BreakwaterR74N04QA.tscn"
const NEW="res://examples/breakwater_r74/BreakwaterR74R401CentralRecoveredQA.tscn"
const LONG="res://examples/breakwater_r74/BreakwaterR74R401LongClosedQA.tscn"
const NORTH="res://examples/breakwater_r74/BreakwaterR74R401NorthClosedQA.tscn"
const N01="res://examples/breakwater_r74/BreakwaterR74N01FreightClosedQA.tscn"
const N01_NORTH="res://examples/breakwater_r74/BreakwaterR74N01NorthClosedQA.tscn"
const N01_SOUTH="res://examples/breakwater_r74/BreakwaterR74N01SouthClosedQA.tscn"
const N01_APPROACH="res://examples/breakwater_r74/BreakwaterR74N01ApproachClosedQA.tscn"
var n01_approach := "--n01-approach" in OS.get_cmdline_user_args()
var n01_south := "--n01-south" in OS.get_cmdline_user_args()
var n01_north := "--n01-north" in OS.get_cmdline_user_args()
const N01_JOIN="res://examples/breakwater_r74/BreakwaterR74N01JoinTrialQA.tscn"
var n01_join := "--n01-join" in OS.get_cmdline_user_args()
var n01_pass := n01_join or n01_approach or n01_south or n01_north or "--n01" in OS.get_cmdline_user_args()
const FAR="res://examples/breakwater_r74/BreakwaterR74R401FarClosedQA.tscn"
var far_pass := "--far" in OS.get_cmdline_user_args()
var north_pass := OS.get_cmdline_user_args().has("--north")
const E06_WORKSHOP="res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn"
var e06_pass := "--e06-workshop" in OS.get_cmdline_user_args()
const N05_CAMPUS="res://examples/breakwater_r74/BreakwaterR74N05CampusClosedQA.tscn"
var n05_pass := "--n05-campus" in OS.get_cmdline_user_args()
var narrow_pass := e06_pass or n05_pass
var long_pass := OS.get_cmdline_user_args().has("--long")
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
 for i in range(94 if narrow_pass or far_pass or north_pass or n01_pass else 83):
  for j in range(275 if n01_join else 105):
   var x:float=(-306.17 if n05_pass else -53.17 if e06_pass else -377.17 if far_pass else -349.17 if n01_pass else -403.17)+(.60 if far_pass else .492)*i
   var z:float=((-36.89 if (n01_join or n01_approach) else -8.89 if n01_south else 51.11 if n01_north else 21.11)+.50*j) if n01_pass else ((-57.11+.50*j) if n05_pass else (16.11+.50*j) if e06_pass else (259.11+.50*j) if far_pass else (143.11+.60*j) if north_pass else (82.11+.439*j))
   var h:=ray(Vector3(x,7,z),Vector3(x,-5,z))
   found.append([Vector2(x,z),str(h.collider.name),h.position.y] if not h.is_empty() else [Vector2(x,z)])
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
 var w:Node3D=load((N01_JOIN if n01_join else N01_APPROACH if n01_approach else N01_SOUTH if n01_south else N01_NORTH if n01_north else N01) if n01_pass else (N05_CAMPUS if n05_pass else E06_WORKSHOP if e06_pass else FAR if far_pass else NORTH if north_pass else (LONG if long_pass else NEW))).instantiate()
 root.add_child(w)
 for i in 8:await physics_frame
 var t:Node=w.get_node("R74Terrain")
 var caps:Node=w.get_node("R401CentralHolds")
 ck(t.r401_central_installed,"road installed")
 ck(caps.closed_ready,"caps installed")
 if not errs.is_empty():
  print(JSON.stringify({"errors":errs,"cuts":t._r401_central_cuts.size(),"reserves":t._r401_central_reservations.size()}));quit(1);return
 var after:=protected()
 var max_old:=0.
 var outside:=0
 for i in before.size():
  var at:Vector2=before[i][0]
  var near_cut:=false
  for cut:Dictionary in t._r401_central_cuts:
   if not cut.bounds.grow(.03).has_point(at):continue
   var contour:=PackedVector2Array()
   for p:Vector3 in cut.verts:contour.append(Vector2(p.x,p.z))
   if Geometry2D.is_point_in_polygon(at,contour):
    near_cut=true
    break
   for k in contour.size():
    if Geometry2D.get_closest_point_to_segment(at,contour[k],contour[(k+1)%contour.size()]).distance_to(at)<.03:
     near_cut=true
     break
  if near_cut:continue
  outside+=1
  if before[i].size()==3 and after[i].size()==3:
   max_old=maxf(max_old,absf(before[i][2]-after[i][2]))
  ck(before[i].size()==after[i].size() and (before[i].size()==1 or (before[i][1]==after[i][1] and absf(before[i][2]-after[i][2])<=.00010)),["exterior",i,before[i],after[i]])
 var new_shapes:=shape_locks(w)
 for key:String in old_shapes:
  var expected:Array=old_shapes[key]
  var actual:Array=new_shapes.get(key,[])
  ck(actual.size()==3 and actual[0].is_equal_approx(expected[0]) and actual[1]==expected[1] and actual[2]==expected[2],["old body",key,expected,actual])
 var prefix := ("N01JoinTrial" if n01_join else "N01Approach" if n01_approach else "N01South" if n01_south else "N01North" if n01_north else "N01Freight") if n01_pass else "N05Campus" if n05_pass else "E06Workshop" if e06_pass else "R401Central"
 var max_floor:=0.
 var floor_rays:=0.
 var floor_steps := (1145 if n01_join else 243 if n01_south or n01_approach else 273 if n01_north else 280) if n01_pass else (243 if n05_pass else 293 if e06_pass else 428 if far_pass else 500 if north_pass else (820 if long_pass else 141))
 for i in range(floor_steps):
  var s:=(79.26 if (n01_join or n01_approach) else 106.26 if n01_south else 166.51 if n01_north else 135.26)+.1000*i if n01_pass else (46.51+.10*i if n05_pass else 8.51+.10*i if e06_pass else 411.26+.10*i if far_pass else 270.01+.10015*i if north_pass else (122.51+.09997*i if long_pass else 219.01+.0998*i))
  for u:float in ([-5.30,-4.82,-4.58,-3.21,-2.69,-1.81,-.21,0.,.21,1.81,2.69,3.21,4.58,4.82,5.30] if narrow_pass else [-6.20,-5.72,-5.48,-4.11,-3.59,-1.81,-.21,0.,.21,1.81,3.59,4.11,5.48,5.72,6.20]):
   if n01_join and absf(u)>float(t._closed_cut_half_at(s,signf(u)))-.01:continue
   floor_rays+=1
   var p:Vector2=t._r401_central_xz(s,u)
   var y:float=t.r401_central_surface_y(s,u)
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
 for pair:Vector2 in (([Vector2(80.66,1.),Vector2(192.34,-1.)] if n01_join else [Vector2(80.66,1.),Vector2(102.09,-1.)] if n01_approach else [Vector2(107.66,1.),Vector2(129.09,-1.)] if n01_south else [Vector2(167.91,1.),Vector2(192.34,-1.)] if n01_north else [Vector2(136.66,1.),Vector2(161.84,-1.)]) if n01_pass else [Vector2(47.91,1.),Vector2(69.34,-1.)] if n05_pass else [Vector2(9.91,1.),Vector2(36.34,-1.)] if e06_pass else [Vector2(412.66,1.),Vector2(452.59,-1.)] if far_pass else [Vector2(271.41,1.),Vector2(318.59,-1.)] if north_pass else [Vector2(123.91,1.),Vector2(203.09,-1.)] if long_pass else [Vector2(220.41,1.),Vector2(231.59,-1.)]):
  var n:Vector2=t.r401_central_right_at(pair.x)
  var q:=Vector3(-n.y,0,n.x)
  for u:float in ([-4.6,-3.55,-2.5,-1.4,0.,1.4,2.5,3.55,4.6] if narrow_pass else [-5.5,-4.1,-3.,-2.,0.,2.,3.,4.1,5.5]):
   var p:Vector2=t._r401_central_xz(pair.x,u)
   var y:float=t.r401_central_surface_y(pair.x,u)
   var base:=Vector3(p.x,y+.46,p.y)
   for d:float in [-1.,1.]:
    var h:=ray(base+q*.7*d,base-q*.7*d)
    ck(not h.is_empty() and (h.collider.is_in_group("r401_central_terminal_guard") if n01_pass or narrow_pass else str(h.collider.name).begins_with("R401")),["cap",pair.x,u,d,str(h.collider.name) if not h.is_empty() else ""])
 if n01_join:
  ck(caps.installed.size()==2,"only original outer caps")
  for s:float in [102.09,102.25,105.,107.5,107.66,129.09,129.25,132.4,136.5,136.66,161.84,162.,164.8,167.75,167.91]:
   var normal:Vector2=t.r401_central_right_at(s)
   var travel:=Vector3(-normal.y,0,normal.x)
   for u:float in [-3.40,-1.65,0.,1.65,3.40]:
    var pos:Vector2=t._r401_central_xz(s,u)
    var q:=Vector3(pos.x,t.r401_central_surface_y(s,u)+.46,pos.y)
    ck(ray(q+travel*.60,q-travel*.60).is_empty(),["old internal barrier gone",s,u])
    var h:=ray(q,q-Vector3.UP)
    ck(not h.is_empty() and str(h.collider.get_parent().name)==prefix+"Carriageway",["one native carriageway",s,u])
 ck(w.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro")
 var seams:=n01_native_seams(t,prefix) if n01_pass or far_pass or narrow_pass else {}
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
 var export_dir:String=OS.get_environment("R401_NATIVE_FOOTPRINT")
 if not export_dir.is_empty():
  var f:=FileAccess.open(export_dir,FileAccess.WRITE)
  ck(f!=null,"opened native footprint output")
  if f!=null:f.store_string(JSON.stringify(footprint))
 ck(outside>=7000,"adequate exterior coverage")
 var result:Dictionary={"checks":checks,"fail":errs.size(),"first":errs.slice(0,5),"last":errs.slice(-12),"max_exterior_drift_mm":1000.*max_old,"max_floor_delta_mm":1000.*max_floor,"retained_shapes":old_shapes.size(),"exterior_columns":outside,"floor_rays":floor_rays,"bidirectional_cap_rays":36}
 if n01_pass:result["n01_seams"]=seams
 if far_pass:result["r401_seams"]=seams
 if e06_pass:result["e06_seams"]=seams
 if n05_pass:result["n05_seams"]=seams
 print(JSON.stringify(result))
 quit(int(not errs.is_empty()))

func n01_native_seams(t:Node,prefix:String) -> Dictionary:
 var vertices:Dictionary={}
 var pairs:=0
 var max_seam:=0.
 for region:String in t.P75_REGIONS:
  var collider:CollisionShape3D=t.get_node(prefix+region+"/Collision").get_child(0)
  var faces:PackedVector3Array=collider.shape.get_faces()
  var coords:PackedVector2Array=t._r401_central_parts[0][region].coords
  ck(faces.size()==coords.size(),["face coordinate count",region])
  var seen:Dictionary={}
  for i in mini(faces.size(),coords.size()):
   var key:Vector2=coords[i]
   if seen.has(key):
    continue
   seen[key]=true
   var point:=collider.to_global(faces[i])
   if vertices.has(key):
    var jump:float=point.distance_to(vertices[key])
    max_seam=maxf(max_seam,jump)
    pairs+=1
    ck(jump<=.00002,["native region seam",region,key,jump])
   else:
    vertices[key]=point
 ck(pairs>=250,"sampled sufficient hard/feather/footway joins")
 return {"shared_vertices":pairs,"delta_mm":1000.*max_seam}
