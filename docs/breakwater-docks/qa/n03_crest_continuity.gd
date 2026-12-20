extends "res://tests/diagnostics/e03_synthetic_support_ab.gd"

func height(x: float, z: float) -> float:
	if mode.begins_with("rounded_"):
		var radius := mode.trim_prefix("rounded_").to_float()
		var a := absf(x-18.)
		var edge := radius*.22
		return -.5*a*a/radius if a <= edge else -.5*edge*edge/radius-.22*(a-edge)
	if mode == "convex_grid":
		return -absf(x - 18.) * .22
	return super.height(x, z)

# The positive controls use only stock inputs and no assisted rolling binding.
# A one-frame floor flag is not counted as release: require consecutive air and
# enough capsule-centre rise above the supporting ray to distinguish road noise.
func run_control(profile: String, dir: float, pop: bool, initial_speed: float) -> Dictionary:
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
	r.heading = Vector3(dir, 0., 0.)
	r.velocity = r.heading.slide(floor_hit.normal).normalized() * initial_speed
	r.jump_requested = pop
	var air_run := 0
	var onset: Dictionary = {}
	var released: Dictionary = {}
	var longest_air := 0
	var air_peak := 0.0
	var peak_for_release := 0.0
	var min_floor_x_near_release := -1.
	var max_gap := 0.
	var wrong_owner := 0
	var side_ticks := 0
	var prior_ground := spawn_grounded
	var landing_after_release := false
	for tick in 100:
		var before := r.global_position
		var normal := r.get_floor_normal() if prior_ground else Vector3.UP
		var xz := Vector3(r.velocity.x,0.,r.velocity.z)
		var rows: Array = []
		var ds: Array[float] = [xz.length()/60.,xz.length()/30.,xz.length()/20.,.05,.10,.20,.30]
		if OS.get_environment("N03_CREST_STRIPS") != "0" and prior_ground and xz.length() > .0001:
			for lateral in [-.18,0.,.18]:
				var start := before+Vector3(0.,0.,lateral*signf(xz.x))
				var anchor := support(start,[r.get_rid()])
				var residuals: Array = []
				for d in ds:
					var delta := xz.normalized()*d
					var future := support(start+delta,[r.get_rid()])
					residuals.append(1000.*(future.position.y-anchor.position.y+normal.dot(delta)/normal.y) if not future.is_empty() and not anchor.is_empty() and future.rid==body.get_rid() and anchor.rid==body.get_rid() else null)
				rows.append(residuals)
		var observed := {"x":before.x,"velocity_x":r.velocity.x,"velocity_y":r.velocity.y,"normal_dot":r.velocity.dot(normal),"offsets_m":ds,"rows_mm":rows}
		await step()
		var at := r.global_position
		if at.x < 1. or at.x > 35.:
			break
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at - Vector3.UP * 8., 1, [r.get_rid()])
		var h := root3.get_world_3d().direct_space_state.intersect_ray(ray)
		if h.is_empty() or h.collider != body:
			wrong_owner += 1
		else:
			var gap: float = at.y - h.position.y - settle_gap
			max_gap = maxf(max_gap, gap)
			if not r.is_on_floor():
				air_peak = maxf(air_peak, gap)
		if r.is_on_wall():
			side_ticks += 1
		if not r.is_on_floor():
			if prior_ground:
				min_floor_x_near_release = at.x
				onset = observed
			air_run += 1
			longest_air = maxi(longest_air, air_run)
		else:
			if air_run >= 6 and air_peak >= .08:
				landing_after_release = true
				released = onset
				peak_for_release = air_peak
			air_run = 0
			air_peak = 0.0
		prior_ground = r.is_on_floor()
		if landing_after_release:
			break
	if not spawn_grounded or floor_hit.collider != body or wrong_owner != 0 or side_ticks != 0:
		issues.append("spawn/support ownership or wall hit in %s heading %s" % [profile, dir])
	if (pop or profile == "convex_grid") and (longest_air < 6 or max_gap < .08 or not landing_after_release):
		issues.append("no sustained release and landing in %s heading %s" % [profile, dir])
	if not pop and profile == "convex_grid" and absf(min_floor_x_near_release - 18.) > .60:
		issues.append("non-input release did not start at the convex crest")
	r.queue_free()
	body.queue_free()
	for i in 3:
		await step()
	return {"profile":profile,"dir":dir,"jump_input":pop,"triangles":triangles,
		"initial_speed_m_s":initial_speed,"spawn_grounded":spawn_grounded,
		"longest_air_ticks":longest_air,"max_excess_gap_m":max_gap,
		"release_x":min_floor_x_near_release,"landed":landing_after_release,"release_gap_m":peak_for_release,"onset":released,
		"side_ticks":side_ticks,"wrong_owner":wrong_owner}

func run() -> void:
	var version := Engine.get_version_info()
	if version.hash != "6b1d9928daae3867beddb1110a99468b4b09cf34" or version.major != 4 or version.minor != 8 or version.patch != 0 or version.status != "stable" or Engine.physics_ticks_per_second != 60:
		print("Wrong engine/settings ",version)
		quit(2)
		return
	root3 = Node3D.new()
	root.add_child(root3)
	var trials: Array = []
	for dir in [-1., 1.]:
		trials.append(await run_control("flat_grid",dir,true,4.15))
		trials.append(await run_control("graded_grid",dir,true,4.15))
		trials.append(await run_control("convex_grid",dir,false,10.0))
		for profile in ["rounded_3","rounded_6","rounded_12","rounded_24"]:
			for speed in [4.15,8.,10.,14.]:
				trials.append(await run_control(profile,dir,false,speed))
	print("N03_CREST_CONT ",JSON.stringify({"version":version,"fixed_hz":Engine.physics_ticks_per_second,"trials":trials,"issues":issues}))
	quit(0 if issues.is_empty() else 1)
