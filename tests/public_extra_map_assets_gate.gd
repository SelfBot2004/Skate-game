extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var holder = preload("res://examples/map_assets/course_preview.gd").new()
	root.add_child(holder)
	var errors: Array[String] = []
	for id: String in ["practice","metro_park","summit_park","street_district"]:
		var course: Node3D = holder.assemble(id)
		await physics_frame
		await physics_frame
		var p: Vector3 = course.spawn_point(0)
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p - Vector3.UP * 4.0)
		var support := course.get_world_3d().direct_space_state.intersect_ray(ray)
		if support.is_empty() or not course.contains_world(p) or course.get_child_count() < 3:
			errors.append(id)
		course.free()
	print("PUBLIC_EXTRA_MAP_ASSETS ", JSON.stringify({"validated":4-errors.size(),"failures":errors}))
	holder.free()
	quit(0 if errors.is_empty() else 1)
