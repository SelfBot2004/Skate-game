extends SceneTree
const PREVIEW := preload("res://examples/breakwater_r74/BreakwaterR74H07QAPreview.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var page := PREVIEW.instantiate()
	var site := page.get_node("T34Site") as Node3D
	var terrain := page.get_node("R74Terrain")
	site.rotation_degrees.y += 3.0
	root.add_child(page)
	for i in 4:
		await physics_frame
		await process_frame
	var world := site.get_world_3d().direct_space_state
	var params := PhysicsRayQueryParameters3D.create(Vector3(-171, 4, 262), Vector3(-171, -0.5, 262))
	params.hit_back_faces = true
	var found := world.intersect_ray(params)
	var errors: Array[String] = []
	if not terrain.generated or not terrain.tie_generated or terrain.t34_generated:
		errors.append("Invalid pose should drop only the new terrace")
	if site.visible or site.process_mode != Node.PROCESS_MODE_DISABLED or site.has_node("T34Pad"):
		errors.append("Invalid terrace left visible, enabled or attached")
	if found.is_empty() or not str(found.collider.name).begins_with("Macro"):
		errors.append("Original formation disappeared or got an invalid ride collider")
	print("T34_INVALID_POSE ", JSON.stringify({"errors":errors,"collider":"" if found.is_empty() else str(found.collider.name)}))
	quit(0 if errors.is_empty() else 1)
