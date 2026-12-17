extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var preview = preload("res://examples/map_assets/breakwater.tscn").instantiate()
	root.add_child(preview)
	await physics_frame
	await physics_frame
	var docks = preview.docks
	var part_count: int = docks.parts.size()
	var errors: Array[String] = []
	if not preview.ready_ok or part_count < 20:
		errors.append("noncomplete dock scene")
	for path in ["booth", "container", "crane", "drain", "drum", "forklift", "tug", "van"]:
		var imported := load("res://art/bd04/sketchfab/%s.glb" % path) as PackedScene
		if imported == null:
			errors.append("can't import " + path)
	var probe := PhysicsRayQueryParameters3D.create(Vector3(-3.22,12,40.81),Vector3(-3.22,-6,40.81))
	var result: Dictionary = preview.get_world_3d().direct_space_state.intersect_ray(probe)
	if result.is_empty():
		errors.append("no physical freight-quay floor")
	else:
		var contact: Vector3 = result.position
		if absf(contact.y - docks.ground_height(-3.22,40.81)) > 0.08:
			errors.append("freight-quay support does not match terrain")
	print("PUBLIC_BREAKWATER_ASSETS ", JSON.stringify({"parts":part_count,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
