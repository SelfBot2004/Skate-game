extends SceneTree
const QA="res://examples/breakwater_r74/BreakwaterR74OccupiedWelfareQA.tscn"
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
		if str(scene.get_path_to(b)).begins_with("OccupiedWelfareEquipment/"):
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
	var kit:Node3D=scene.get_node("OccupiedWelfareEquipment")
	kit.owner=null
	scene.remove_child(kit)
	root.add_child(scene)
	for i in 8:await physics_frame
	var base:=existing_shapes(scene)
	scene.add_child(kit)
	for i in 8:await physics_frame
	ensure(kit.installed and kit.assemblies.size()==7,"all seven original-source assets on documented walls")
	ensure(kit.source_count.size()==2,"exact two verified Pack06 source models")
	ensure(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one inherited macro owner")
	ensure(existing_shapes(scene)==base,"inherited shapes, transforms and layers unchanged")
	var expected_rids:Array[RID]=[]
	for prop:StaticBody3D in kit.assemblies:expected_rids.append(prop.get_rid())
	var output:={}
	var light_count:=0
	for p:StaticBody3D in kit.assemblies:
		var id:String=p.get_meta("host_id")
		var face:String=p.get_meta("host_face")
		var equip:CollisionShape3D=p.get_node("EquipmentEnvelope")
		var size:Vector3=equip.shape.size
		var bounds:=equip.global_transform*AABB(-size*.5,size)
		var asset:=p.get_node("PremadeWallEquipment")
		for model:MeshInstance3D in asset.find_children("*","MeshInstance3D",true,false):
			ensure(bounds.grow(.001).encloses(model.global_transform*model.get_aabb()),"model inside tested solid box")
		var plate:MeshInstance3D=p.get_node("WallBackingPlate")
		bounds=bounds.merge(plate.global_transform*plate.get_aabb())
		var back:Vector3=p.get_meta("back_face_world")
		var axis:=p.global_basis.z
		var width:=p.global_basis.x
		var farthest:=0.
		for i:float in [-1.0,0.,1.0]:
			var at:=back+width*(minf(.72,size.x*.72)*.42*i)+Vector3.UP*(size.y*.53)
			var hit:=ray(at+axis*.12,at-axis*.23,expected_rids)
			var key: String=str(scene.get_path_to(hit.collider)) if not hit.is_empty() else ""
			ensure(key.begins_with("R71Architecture/"+id+"/"+face+"/"),"existing wall owns mounting plate: "+str(p.name))
			if not hit.is_empty():farthest=maxf(farthest,absf(axis.dot(hit.position-at)))
		ensure(farthest<=.002,"plate at native facade datum")
		var front:=equip.global_position+axis*(size.z*.5)
		var own:=ray(front+axis*.050,front-axis*.05)
		ensure(not own.is_empty() and own.collider==p,"native solid front: "+str(p.name))
		var q:=back+axis*(size.z+.13)
		var base_hit:=ray(q+Vector3.UP*.24,q-Vector3.UP*6.,expected_rids)
		var clear_h:float=bounds.position.y-base_hit.position.y if not base_hit.is_empty() else -1.0
		ensure(not base_hit.is_empty() and clear_h>1.95,"equipment not intersecting ground or head path")
		var beam:=p.get_node_or_null("LocalWelfareSafetyBeam") as SpotLight3D
		if beam!=null:
			light_count+=1
			var direction:Vector3=-beam.global_basis.z
			ensure(direction.y<-.75 and direction.dot(axis)>.30 and not beam.shadow_enabled,"bounded task light aimed down/out")
		output[str(p.name)]={"host":id,"face":face,"source":asset.scene_file_path,
			"bounds_xz":[bounds.position.x,bounds.position.z,bounds.end.x,bounds.end.z],
			"ground_clearance_y_m":clear_h,"max_mount_plane_error_m":farthest}
	ensure(light_count==3,"three purpose-bound safety beams")
	print("OCCUPIED_WELFARE_QA ",JSON.stringify({"checks":checks,"errors":errors,"preserved_collision_shapes":base.size(),
		"light_count":light_count,"imports":kit.source_count,"assemblies":output}))
	quit(int(not errors.is_empty()))
