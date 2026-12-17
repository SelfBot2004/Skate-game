extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://examples/map_assets/weir.tscn") as PackedScene
	if scene == null:
		push_error("Weir Park asset scene failed to load")
		quit(1)
		return
	var preview := scene.instantiate()
	root.add_child(preview)
	await physics_frame
	await physics_frame
	var park := preview.get_node("WeirPark") as Node3D
	var quarter := park.get_node("PracticeQuarterpipe") as Node3D
	var errors: Array[String] = []
	var supported := 0
	for target in [
		[Vector3(0, -0.85, 0), ""],
		[Vector3(7, 0, 11), ""],
		[Vector3(-11.45, 0, -14), ""],
		[Vector3(11.3925, .45, 0), "SpectatorTier0Body"],
		[Vector3(-6.7, .28, 17.7), "OutletMaintenanceSillBody"],
		[Vector3(11.0, .30, -18.5), "QuarterpipeRidingSurface"],
		[Vector3(0, 2.30, -20.65), "FloodWallBody"],
	]:
		var pos: Vector3 = target[0]
		var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 3.0, pos - Vector3.UP * 3.0, 1)
		var hit := root.world_3d.direct_space_state.intersect_ray(query)
		if hit.is_empty() or absf(hit.position.y - pos.y) > .13 or (target[1] != "" and hit.collider.name != target[1]):
			errors.append("Bad surface support at %s : %s" % [pos, hit])
		else:
			supported += 1
	var lengths: Array[float] = []
	for geometry in [park, quarter]:
		var rail: Dictionary = geometry.call("grind_line_world")
		var a: Vector3 = rail.get("start", Vector3.ZERO)
		var b: Vector3 = rail.get("end", Vector3.ZERO)
		var body: StaticBody3D = rail.get("body")
		lengths.append(a.distance_to(b))
		var mid := a.lerp(b, .5)
		var query := PhysicsRayQueryParameters3D.create(mid + Vector3.UP * .5, mid - Vector3.UP * .5, 16)
		var hit := root.world_3d.direct_space_state.intersect_ray(query)
		if not is_instance_valid(body) or hit.is_empty() or hit.collider != body:
			errors.append("Missing grind collision at %s" % mid)
	if absf(lengths[0] - 6.0) > .001 or absf(lengths[1] - 2.9) > .001:
		errors.append("Unexpected rail lengths")
	for landmark in ["NorthFloodControlHouse/BakedFrontElevation", "EastSpectatorShelter", "FloodSpine"]:
		if not park.has_node(landmark):
			errors.append("Missing original landmark: " + landmark)
	var facade := park.get_node_or_null("NorthFloodControlHouse/BakedFrontElevation") as MeshInstance3D
	if facade == null or facade.material_override.albedo_texture.get_size() != Vector2(1024, 384):
		errors.append("Original facade atlas is missing or incorrect")
	var camera := preview.get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(park.global_position) or not camera.get_viewport().get_visible_rect().has_point(camera.unproject_position(park.global_position)):
		errors.append("Overview camera does not frame the park")
	print("PUBLIC_WEIR_MAP_ASSETS ", JSON.stringify({"supports": supported, "rail_lengths_m": lengths, "errors": errors}))
	preview.free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
