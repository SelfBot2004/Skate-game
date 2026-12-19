extends SceneTree
const QA="res://examples/breakwater_r74/BreakwaterR74ArrivalPocketsQA.tscn"
var errors:Array[String]=[]
var checks:=0

func ensure(ok:bool,name:String)->void:
	checks+=1
	if not ok:errors.append(name)

func _initialize()->void:
	run.call_deferred()

func existing_shapes(scene:Node3D)->Dictionary:
	var results:={}
	for b:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		if str(scene.get_path_to(b)).begins_with("ArrivalPausePockets/"):
			continue
		for s:CollisionShape3D in b.find_children("*","CollisionShape3D",true,false):
			var content:Variant=s.shape.get_faces() if s.shape is ConcavePolygonShape3D else s.shape.size if s.shape is BoxShape3D else s.shape.get_class()
			var digest:=HashingContext.new()
			digest.start(HashingContext.HASH_SHA256)
			digest.update(var_to_bytes(content))
			results[str(scene.get_path_to(s))]=[b.collision_layer,s.global_transform,digest.finish().hex_encode()]
	return results

func ray(a:Vector3,b:Vector3,exclude:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))

func run()->void:
	var scene:Node3D=load(QA).instantiate()
	var kit:Node3D=scene.get_node("ArrivalPausePockets")
	kit.owner=null
	scene.remove_child(kit)
	root.add_child(scene)
	for i in 12:await physics_frame
	var base:=existing_shapes(scene)
	scene.add_child(kit)
	for i in 12:await physics_frame
	ensure(kit.status=="installed" and kit.installation.size()==4,"all authored locations accepted: "+kit.status)
	ensure(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one prior macro owner")
	ensure(existing_shapes(scene)==base,"prior native solids/layers/transforms/geometry retained")
	var own:Array[RID]=[]
	var rows:={}
	for p:Dictionary in kit.installation:own.append(p.body.get_rid())
	for p:Dictionary in kit.installation:
		var b:AABB=p.bounds
		var hit:=ray(p.body.global_transform*(b.get_center()+Vector3(0,b.size.y*.7,0)),p.body.global_transform*b.get_center())
		ensure(not hit.is_empty() and hit.collider==p.body,"original asset's blocking collision: "+p.name)
		var mount_y:=0.
		var probes:=0
		for x:float in [b.position.x,b.get_center().x,b.end.x]:
			for z:float in [b.position.z,b.get_center().z,b.end.z]:
				var at:Vector3=p.body.global_transform*Vector3(x,b.position.y,z)
				var floor_hit:=ray(at+Vector3.UP*.06,at-Vector3.UP*.12,own)
				var ok:bool=not floor_hit.is_empty() and floor_hit.collider.name=="MacroFormationCollision"
				ensure(ok,"earlier macro support survived: "+p.name)
				if ok:
					probes+=1
					mount_y=maxf(mount_y,absf(floor_hit.position.y-at.y))
		ensure(probes==9 and mount_y<=.078,"maximum supported pad height: "+p.name)
		var a:AABB=p.reserve
		rows[p.name]={"host":p.host,"type":p.type,"source":p.body.get_node("Pack07Model").scene_file_path,
			"bounds_xz":[a.position.x,a.position.z,a.end.x,a.end.z],"old_floor_probes":probes,
			"maximum_mount_mm":1000.*mount_y}
	print("ARRIVAL_POCKETS_QA ",JSON.stringify({"checks":checks,"errors":errors,"preserved_collision_shapes":base.size(),"placements":rows}))
	quit(int(not errors.is_empty()))
