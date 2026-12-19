extends SceneTree

const CANDIDATE := preload("res://examples/breakwater_r74/BreakwaterR74WeighbridgeDetailQA.tscn")
const DETAIL := preload("res://examples/breakwater_r74/y08_deck_finish/y08_closed_deck.gdshader")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := CANDIDATE.instantiate() as Node3D
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var terrain := scene.get_node("R74Terrain")
	var deck := terrain.get_node_or_null("Y08WeighDeck") as MeshInstance3D
	if deck == null or not deck.material_override is ShaderMaterial:
		printerr("FAIL: no exact closed Y08 deck material")
		quit(1)
		return
	var material := deck.material_override as ShaderMaterial
	var collider := deck.get_node_or_null("Collision") as StaticBody3D
	if collider == null or collider.get_child_count() != 1:
		printerr("Expected exactly one native closed deck body")
		quit(1)
		return
	var coll := collider.get_child(0) as CollisionShape3D
	if coll == null or not coll.shape is ConcavePolygonShape3D:
		printerr("Expected concave closed deck faces")
		quit(1)
		return
	var faces := (coll.shape as ConcavePolygonShape3D).get_faces()
	var vb: PackedVector3Array = deck.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var bounds := deck.get_aabb()
	var count := 0
	var failed := not (material.shader == DETAIL and faces == vb and deck.get_child_count() == 1 		and is_equal_approx(bounds.position.x,-178.5) and is_equal_approx(bounds.position.z,157.1) 		and is_equal_approx(bounds.size.x,18.) and is_equal_approx(bounds.size.z,3.))
	var space := scene.get_world_3d().direct_space_state
	for i in 18:
		for j in 5:
			var x := -178.5 + (float(i)+.334)
			var z := 157.1 + (float(j)+.47)*.60
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,4.,z),Vector3(x,-4.,z)))
			if hit.is_empty() or hit.collider != coll.get_parent():
				failed = true
			count += 1
	print("Y08_CLOSED_DECK_DECOR ",JSON.stringify({"passed":not failed,"exact_floor_vertices":faces.size(),"native_rays":count,"separate_geometry":false}))
	quit(int(failed))
