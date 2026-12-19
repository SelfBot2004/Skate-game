extends SceneTree
## All three licensed prefabs remain decorative; test real hosted facade surfaces.
const BASE := preload("res://examples/breakwater_r74/BreakwaterR74PremadePass2QA.tscn")
const LANE := preload("res://examples/breakwater_r74/marine_utilities/MarineUtilityFacadeDressing.tscn")
var checks:=0
var failures:Array[String]=[]
func _initialize()->void:
	run.call_deferred()
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures.append(what)
func ray(space:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3)->Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
func run()->void:
	var m:=BASE.instantiate() as Node3D
	root.add_child(m)
	for i in 8:await physics_frame
	var s:=m.get_world_3d().direct_space_state
	var old:=m.find_children("*","StaticBody3D",true,false)
	var controls:Array[Vector3]=[]
	for x:float in [-7.,37.5]:
		for dx:float in [-.85,-.45,0.,.45,.85]:
			for z:float in [309.,310.25,312.5,315.,317.5]:
				controls.append(Vector3(x+dx,.3,z))
	var prior:Array=[]
	for p in controls:
		prior.append(ray(s,p+Vector3.UP*1.7,p-Vector3.UP*.7))
	var a:=LANE.instantiate() as Node3D
	m.add_child(a)
	for i in 8:await physics_frame
	for i in controls.size():
		var p:=controls[i]
		var now:=ray(s,p+Vector3.UP*1.7,p-Vector3.UP*.7)
		ck(prior[i]==now,"unchanged staff path probe "+str(p))
	var bounds:Dictionary={}
	var triangles:=0
	for f:Node3D in a.get_children():
		var key:String=f.get_meta("register_anchor")
		var facing:String=f.get_meta("facade")
		var host:=m.get_node_or_null("R71Architecture/"+key+"/"+facing) as Node3D
		ck(host!=null,"native facade exists "+str(f.name))
		if host==null:continue
		var pack: String=f.scene_file_path
		ck(pack.ends_with(".glb") and pack.begins_with("res://art/bd04/premade_shared/"),"canonical actual Pack06 mesh "+str(f.name))
		var first:=true
		var box:=AABB()
		for mi:MeshInstance3D in f.find_children("*","MeshInstance3D",true,false):
			var b:=mi.global_transform*mi.get_aabb()
			box=b if first else box.merge(b)
			triangles+=mi.mesh.get_faces().size()/3
			first=false
		var rear_z:=box.position.z if facing=="south" else box.end.z
		var front_z:=box.end.z if facing=="south" else box.position.z
		var wall_z:=host.global_position.z
		var embed:=rear_z-wall_z
		ck(absf(embed)<.008,"back plate touches facade within 8 mm "+str(f.name))
		ck(box.position.y>=2.28,"maintains head and staff clearance "+str(f.name))
		var at:=Vector3(box.get_center().x,box.get_center().y,front_z)
		var normal:=Vector3(0,0,1 if facing=="south" else -1)
		var back:=Vector3(at.x,at.y,wall_z)-normal*.08
		var hit:=ray(s,at+normal*.04,back)
		ck(not hit.is_empty() and host.is_ancestor_of(hit.collider),"actual wall support behind fixture "+str(f.name))
		if not hit.is_empty():ck(absf(hit.position.z-wall_z)<.005,"accurate facade plane "+str(f.name))
		bounds[f.name]={"host":key,"face":facing,"lower_xyz":[box.position.x,box.position.y,box.position.z],
			"upper_xyz":[box.end.x,box.end.y,box.end.z],"wall_z_m":wall_z,"rear_delta_mm":1000.*embed}
	ck(a.find_children("*","CollisionObject3D",true,false).is_empty(),"no new collisions")
	ck(a.find_children("*","Light3D",true,false).is_empty(),"no runtime lamps or gameplay effect")
	ck(m.find_children("*","StaticBody3D",true,false).size()==old.size(),"same complete collision count")
	for body in old:ck(is_instance_valid(body),"all previous closures and solids retained")
	ck(bounds.size()==10,"expected all working utility fixtures")
	print("MARINE_UTILITY_FACADE_GATE ",JSON.stringify({"checks":checks,"errors":failures,"installed_premade_meshes":bounds.size(),
		"unchanged_staff_controls":controls.size(),"old_bodies":old.size(),"triangles":triangles,"bounds":bounds}))
	quit(int(not failures.is_empty()))
