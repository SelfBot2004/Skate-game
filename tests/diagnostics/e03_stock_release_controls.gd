extends "res://tests/diagnostics/e03_synthetic_support_ab.gd"

func height(x: float, z: float) -> float:
	if mode == "convex_grid":
		return -absf(x - 18.) * .22
	return super.height(x, z)

# The positive controls use only stock inputs and no assisted rolling binding.
# A one-frame floor flag is not counted as release: require consecutive air and
# enough capsule-centre rise above the supporting ray to distinguish road noise.
func run_control(profile: String, dir: float, pop: bool) -> Dictionary:
	mode = profile
	var triangles := make_support()
	for i in 3:
		await step()
	var x := (7. if dir > 0. else 29.) if pop else (15. if dir > 0. else 21.)
	var pos := Vector3(x, height(x, 0.), 0.)
	var floor_hit := support(pos)
	if floor_hit.is_empty() or floor_hit.collider != body:
		issues.append("wrong control spawn floor")
		body.queue_free()
		await step()
		return {}
	var r := Rider.new()
	root.add_child(r)
	r.reset_at(pos + Vector3.UP * .302)
	for i in 24:
		await step()
	var spawn_grounded := r.is_on_floor()
	var settle_gap := r.global_position.y - pos.y
	var initial_speed := 4.15 if pop else 10.0
	r.heading = Vector3(dir, 0., 0.)
	r.velocity = r.heading.slide(floor_hit.normal).normalized() * initial_speed
	r.jump_requested = pop
	var air_run := 0
	var longest_air := 0
	var min_floor_x_near_release := -1.
	var max_gap := 0.
	var wrong_owner := 0
	var side_ticks := 0
	var prior_ground := spawn_grounded
	var landing_after_release := false
	for tick in 100:
		await step()
		var at := r.global_position
		if at.x < 1. or at.x > 35.:
			break
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at - Vector3.UP * 8., 1, [r.get_rid()])
		var h := root3.get_world_3d().direct_space_state.intersect_ray(ray)
		if h.is_empty() or h.collider != body:
			wrong_owner += 1
		else:
			max_gap = maxf(max_gap, at.y - h.position.y - settle_gap)
		if r.is_on_wall():
			side_ticks += 1
		if not r.is_on_floor():
			if prior_ground:
				min_floor_x_near_release = at.x
			air_run += 1
			longest_air = maxi(longest_air, air_run)
		else:
			if air_run >= 6:
				landing_after_release = true
			air_run = 0
		prior_ground = r.is_on_floor()
		if landing_after_release:
			break
	if not spawn_grounded or floor_hit.collider != body or wrong_owner != 0 or side_ticks != 0:
		issues.append("spawn/support ownership or wall hit in %s heading %s" % [profile, dir])
	if longest_air < 6 or max_gap < .08 or not landing_after_release:
		issues.append("no sustained release and landing in %s heading %s" % [profile, dir])
	if not pop and absf(min_floor_x_near_release - 18.) > .60:
		issues.append("non-input release did not start at the convex crest")
	r.queue_free()
	body.queue_free()
	for i in 3:
		await step()
	return {"profile":profile,"dir":dir,"jump_input":pop,"triangles":triangles,
		"initial_speed_m_s":initial_speed,"spawn_grounded":spawn_grounded,
		"longest_air_ticks":longest_air,"max_excess_gap_m":max_gap,
		"release_x":min_floor_x_near_release,"landed":landing_after_release,
		"side_ticks":side_ticks,"wrong_owner":wrong_owner}

func run() -> void:
	root3 = Node3D.new()
	root.add_child(root3)
	var results: Array = []
	for dir in [-1., 1.]:
		results.append(await run_control("flat_grid",dir,true))
		results.append(await run_control("graded_grid",dir,true))
		results.append(await run_control("convex_grid",dir,false))
		if OS.get_environment("E03_BLEND_RELEASE") == "1":
			for profile: String in ["dense_crown_sharp","dense_crown_round_50mm","dense_crown_round_150mm"]:
				results.append(await run_control(profile,dir,true))
	print("E03_STOCK_RELEASE_CONTROLS ",JSON.stringify({
		"engine":Engine.get_version_info().string,"fixed_hz":Engine.physics_ticks_per_second,
		"results":results,"issues":issues}))
	quit(0 if issues.is_empty() else 1)
