extends SceneTree
const BASE := "res://examples/breakwater_r74/BreakwaterR74H07CopedQA.tscn"
const NEW := "res://examples/breakwater_r74/BreakwaterR74H07DressedQA.tscn"
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: run.call_deferred()

func require(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures.append(label)

func ray(a: Vector3,b: Vector3,layer:=1) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,layer))

func lock(a: Node3D) -> Dictionary:
	var locks := {}
	for body: StaticBody3D in a.find_children("*","StaticBody3D",true,false):
		var path := str(a.get_path_to(body))
		if path.begins_with("H07PracticeRail/"): continue
		var pieces: Array = []
		for leaf: CollisionShape3D in body.find_children("*","CollisionShape3D",true,false):
			var shape := leaf.shape
			var values: Variant = shape.get_faces() if shape is ConcavePolygonShape3D else shape.size if shape is BoxShape3D else shape.get_class()
			pieces.append([leaf.transform, hash(values)])
		locks[path]=[body.global_transform,body.collision_layer,body.collision_mask,pieces]
	return locks

func control_sweep() -> Array:
	var hits := []
	# 16.5 m around the original T34 run-up, side bypasses and landing.
	for x: float in [-175.8,-174.3,-173.2,-172.0,-171.0,-170.0,-168.2]:
		for i in 67:
			var at := Vector3(x,0.,255.+float(i)*.25)
			var hit := ray(at+Vector3.UP*15.,at-Vector3.UP*6.)
			hits.append([hit.collider.get_path().get_concatenated_subnames(),hit.collider.name,
				str(hit.collider.get_parent().name),hit.position.y,hit.normal] if not hit.is_empty() else [])
	return hits

func run() -> void:
	var base: Node3D=load(BASE).instantiate()
	root.add_child(base)
	for _i in 4: await physics_frame
	var a := lock(base)
	var controls := control_sweep()
	base.free()
	var stage: Node3D=load(NEW).instantiate()
	root.add_child(stage)
	for _i in 8: await physics_frame
	var rail := stage.get_node("H07PracticeRail")
	var b := lock(stage)
	require(a.size()>0 and a.size()==b.size(),"expected and unchanged inherited body count")
	for p in a: require(b.get(p)==a[p],"inherited shape "+p)
	var latest := control_sweep()
	for i in controls.size(): require(controls[i]==latest[i],"existing T34 control "+str(i))
	require(rail.installed,"source rail was installed on its guarded native ground")
	require(stage.get_node("PracticeRailReview").is_current(),"new QA camera active")
	if not rail.installed:
		print(JSON.stringify({"checks":checks,"failures":failures,"floor_variation_m":rail.ground_variation_m,"inherited":a.size()}))
		quit(1)
		return
	var line: Dictionary = rail.rail_line()
	var mat_mesh: MeshInstance3D=rail.get_node("TevyCompatibleLOD1").find_children("*","MeshInstance3D",true,false).front()
	var relative: Transform3D = rail.global_transform.affine_inverse()*mat_mesh.global_transform
	var asset_box: AABB = relative*mat_mesh.get_aabb()
	require(asset_box.size.is_equal_approx(Vector3(4.,.5039216,4.)),"exact imported model deck and rail bounds")
	require(mat_mesh.mesh.get_surface_count()==2,"original model material surfaces retained")
	require(rail.find_children("*","StaticBody3D",true,false).size()==5,"one pad, three posts, one rail")
	require(line.start.distance_to(line.end)>2.919 and line.start.distance_to(line.end)<2.921,"exact authored 2.92 m span")
	var base_y: float=rail.global_position.y
	for x:float in [-1.95,-1.25,-.8,0.,.8,1.25,1.95]:
		for z:float in [-1.95,-1.25,-.8,0.,.8,1.25,1.95]:
			var at: Vector3=rail.global_position+Vector3(x,.30,z)
			var hit := ray(at,at-Vector3.UP*.40)
			if is_equal_approx(x,0.) and is_equal_approx(z,0.): continue
			require(not hit.is_empty() and hit.collider.name==&"PracticeRailFooting" and absf(hit.position.y-(base_y+.10))<.00025,
					"matching flat pad elevation at "+str(Vector2(x,z)))
	for i in 25:
		var v:Vector3=(line.start as Vector3).lerp(line.end,float(i)/24.)
		var hit := ray(v+Vector3.UP*.60,v-Vector3.UP*.12,16)
		require(not hit.is_empty() and hit.collider==line.body and hit.position.distance_to(v)<.00025,
				"authored grind mounts to connected exact top "+str(i))
	for x:float in [-2.35,0.,2.35]:
		for z:float in [-5.40,-4.3,-2.4,2.4,4.3,5.4]:
			var at:Vector3=rail.global_position+Vector3(x,0,z)
			var floor_hit := ray(at+Vector3.UP*2.,at-Vector3.UP*2.)
			require(not floor_hit.is_empty() and floor_hit.collider.name==&"MacroFormationCollision","native clear run-out "+str(Vector2(x,z)))
	var result := {"checks":checks,"failures":failures,"floor_variation_m":rail.ground_variation_m,
		"inherited":a.size(),"protected_t34_columns":controls.size(),"origin_y_m":base_y,
		"steel_world_y_m":line.start.y,"run_out_per_end_m":3.4,"scene":NEW}
	print("H07_PRACTICE_RAIL "+JSON.stringify(result))
	quit(0 if failures.is_empty() else 1)
