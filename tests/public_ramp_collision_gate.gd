extends SceneTree
## Checks live public ramp surfaces, not just their profile formula.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var lab = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	lab.rider.set_physics_process(false)
	await physics_frame
	await physics_frame
	var state := root.world_3d.direct_space_state
	var errors: Array[String] = []
	var ramps := 0
	var rays := 0
	var maximum_error := 0.0
	for child in lab.get_children():
		var ramp := child as SkateRamp
		if ramp == null:
			continue
		ramps += 1
		var ramp_collider: StaticBody3D = null
		for part in ramp.get_children():
			if part is StaticBody3D:
				ramp_collider = part
				break
		if ramp_collider == null:
			errors.append("Missing collider for %dm ramp" % ramp.drop)
			continue
		# Runout is coincident with world ground in the legacy prototype.
		# Isolate the ramp collider to ensure the ground cannot mask a missing seam.
		var exclude: Array[RID] = [lab.rider.get_rid()]
		for node in lab.get_children():
			if node is StaticBody3D:
				exclude.append(node.get_rid())
		for x: float in [-SkateRamp.WIDTH * .45, 0.0, SkateRamp.WIDTH * .45]:
			var samples: Array[Vector2] = [
				Vector2(-7.0, ramp.drop),
				Vector2(0.0, ramp.drop),
				Vector2(ramp.run - .1, SkateRamp.profile(ramp.drop, ramp.run, ramp.run - .1)),
				Vector2(ramp.run, 0.0),
				Vector2(ramp.run + 11.0, 0.0),
				Vector2(ramp.run + 22.0, 0.0),
			]
			for i in range(1, 33):
				var u := float(i) / 33.0
				var z := ramp.run * u
				samples.append(Vector2(z, SkateRamp.profile(ramp.drop, ramp.run, z)))
				samples.append(Vector2(ramp.run + 22.0 + ramp.kicker_length * u, ramp.kicker_height * u * u))
			for sample in samples:
				rays += 1
				var pos := ramp.to_global(Vector3(x, sample.y, sample.x))
				var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 3.0, pos - Vector3.UP * 3.0, 0xffffffff, exclude)
				var hit := state.intersect_ray(query)
				if hit.is_empty() or hit.collider != ramp_collider:
					errors.append("%dm ramp is missing support at x=%.2f z=%.2f" % [ramp.drop, x, sample.x])
					continue
				var error := absf(hit.position.y - pos.y)
				maximum_error = maxf(maximum_error, error)
				if error > .005 or hit.normal.y <= .25:
					errors.append("%dm ramp support mismatch at x=%.2f z=%.2f" % [ramp.drop, x, sample.x])
	if ramps != 5:
		errors.append("Expected 5 built ramps, saw %d" % ramps)
	if rays != 1050:
		errors.append("Expected 1050 probes, ran %d" % rays)
	print("PUBLIC_RAMP_COLLISION ", JSON.stringify({"ramps": ramps, "rays": rays, "max_surface_error_m": maximum_error, "errors": errors}))
	lab.free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
