extends SceneTree
const ART:=preload("res://examples/breakwater_r74/streets/road_wear/PortRoadWear.tscn")
var samples:=0
var errors:Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")

func _sample(point:Vector3) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.28,point-Vector3.UP*.28)
	return root.world_3d.direct_space_state.intersect_ray(q)

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	var chosen:=args[0] if args.size() else "res://examples/breakwater_r74/BreakwaterR74N03QA.tscn"
	var packed:=load(chosen) as PackedScene
	if packed==null:
		quit(2)
		return
	var scene:=packed.instantiate()
	var prior := scene.get_node_or_null("PortRoadWear")
	if prior != null:
		prior.free()
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var t:=scene.get_node("R74Terrain")
	var art:=ART.instantiate()
	var specs:Array[Dictionary]=[]
	for key:String in ["n03","n04"]:
		if t.get(key+"_installed")!=true:
			continue
		var patches:Variant=art.get(key.to_upper()+"_REPAIRS")
		var prefix:Variant=art.get(key.to_upper()+"_PREFIX")
		if not patches is Array or not prefix is String:
			errors.append(key+" exact layout unavailable")
			continue
		for i:int in patches.size():
			var road:=t.get_node_or_null(prefix+str(i+1)+"Carriageway") as MeshInstance3D
			if road==null:
				errors.append(key+" missing body "+str(i+1))
				continue
			var body:=road.get_child(0) as StaticBody3D
			var spec:Dictionary={"node":road,"mesh":road.mesh,"baseline":[],"test_points":[],"repair_count":patches[i].size(),"body":body,"original_material":road.material_override}
			for p:Vector4 in patches[i]:
				for ds:float in [-absf(p.z)*.70,0.,absf(p.z)*.70]:
					for du:float in [-p.w*.65,0.,p.w*.65]:
						var s:=p.x+ds
						var u:=p.y+du
						var middle:Vector3=t.call(key+"_center_at",s)
						var axis:Vector2=t.call(key+"_right_at",s)
						var y:float=t.call(key+"_surface_y",s,u)
						var point:Vector3=t.to_global(Vector3(middle.x+axis.x*u,y,middle.z+axis.y*u))
						spec.test_points.append(point)
						spec.baseline.append(_sample(point))
			specs.append(spec)
	scene.add_child(art)
	await physics_frame
	for each:Dictionary in specs:
		if each.node.material_override == each.original_material:
			errors.append(str(each.node.name)+" inherited finish unchanged")
		if each.node.mesh!=each.mesh or art.mounted.get(each.node.name)!=each.repair_count:
			errors.append(str(each.node.name)+" mesh or material registration");
		if each.node.material_override.get_shader_parameter("repair_count")!=each.repair_count:
			errors.append(str(each.node.name)+" shader repair argument");
		var overrides:Variant=each.node.material_override.get_shader_parameter("local_repairs")
		if not overrides is PackedVector4Array or overrides.size()!=8:
			errors.append(str(each.node.name)+" parameter cardinality");
		for i in each.test_points.size():
			var old:Dictionary=each.baseline[i]
			var now:=_sample(each.test_points[i])
			samples+=1
			if old.is_empty() or now.is_empty() or now.collider!=each.body or old!=now:
				errors.append(str(each.node.name)+" exact native road sample "+str(each.test_points[i]))
	if chosen.contains("N04") and (t.get("n04_installed")!=true or specs.size()!=9 or samples!=189):
		errors.append("N04 scene did not exercise four basin arms alongside five perimeter arms")
	if specs.is_empty() or not art.find_children("*","CollisionObject3D",true,false).is_empty():
		errors.append("surface installer unavailable or added collision")
	print("Network wear: %d native surfaces, %d exact before/after contacts, %d failures" % [specs.size(),samples,errors.size()])
	for i in mini(errors.size(),24):
		push_error(errors[i])
	quit(1 if errors.size()>0 else 0)
