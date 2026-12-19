extends SceneTree
## Runtime-only route check for an actual closed QA scene. No test slabs, no
## global rider/controller edits, no pads installed by this script.
const Rider := preload("res://scripts/rider.gd")
var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _frame() -> void:
	await physics_frame
	await process_frame

func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func _ray(scene: Node3D, point: Vector3, exceptions: Array[RID] = []) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP*1.1,point-Vector3.UP*1.5,1,exceptions)
	return scene.get_world_3d().direct_space_state.intersect_ray(ray)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 and not (args.size() == 2 and args[1] == "--unassisted"):
		printerr("Provide one JSON route specification after --")
		quit(2)
		return
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not source is Dictionary:
		printerr("No route specification: " + args[0])
		quit(2)
		return
	var packed := load(String(source.scene)) as PackedScene
	if packed == null:
		printerr("Unavailable closed candidate scene")
		quit(2)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await _frame()
	var guide := scene.get_node_or_null(String(source.origin)) as Node3D
	if guide == null:
		printerr("Missing candidate origin node at " + String(source.origin))
		quit(2)
		return
	var rows: Array[Dictionary] = []
	for lane: Dictionary in source.trials:
		var row: Dictionary = await _trial(scene,guide,lane)
		rows.append(row)
		if not row.pass:
			errors.append("%s: %s" % [row.name, JSON.stringify(row.errors)])
	var samples: Array[Dictionary] = []
	for p: Dictionary in source.get("surface_probes",[]):
		var q := guide.to_global(_v(p.local))
		var hit := _ray(scene,q)
		var name_hit := _label(hit.collider) if not hit.is_empty() else ""
		var local_y := guide.to_local(hit.position).y if not hit.is_empty() else -999.0
		var good := not hit.is_empty() and String(p.label) in name_hit and absf(local_y-float(p.y_m))<=float(p.get("tol_m",.007))
		if not good: errors.append("Expected support at %s, got %s y%.4f" % [p.local,name_hit,local_y])
		samples.append({"point":p.local,"collider":name_hit,"y_m":local_y,"pass":good})
	var obstacles: Array[Dictionary] = []
	for pair: Dictionary in source.get("obstruction_probes",[]):
		var prior := guide.to_global(_v(pair.from))
		var goal := guide.to_global(_v(pair.to))
		var found := scene.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(prior,goal,1))
		var who: String = str(found.collider.name) if not found.is_empty() else ""
		var approved := not found.is_empty() and String(pair.label) in who
		if not approved:errors.append("Named barrier not found by horizontal ray %s" % str(pair.from))
		obstacles.append({"from":pair.from,"to":pair.to,"hit":who,"pass":approved})
	for p: Array in source.get("held_empty_probes",[]):
		var hit := _ray(scene,guide.to_global(_v(p)))
		if not hit.is_empty(): errors.append("Expected held void, got collider at %s" % str(p))
	for p: Array in source.get("held_bowl_shell_probes",[]):
		var t := scene.get_node_or_null("R74Terrain")
		var b := scene.get_node_or_null("R74Terrain/H03Bowl/Collision")
		var at := guide.to_global(_v(p))
		var query := PhysicsRayQueryParameters3D.create(at+Vector3.UP*4.,at-Vector3.UP*8.,1)
		var roof := scene.get_world_3d().direct_space_state.intersect_ray(query)
		if t==null or not t.has_method("h03_surface_y") or b==null or not t.h03_generated or roof.is_empty() or roof.collider!=b or absf(roof.position.y-t.h03_surface_y(Vector2(at.x,at.z)))>.009:
			errors.append("Expected exact closed H03 shell under protected probe %s" % str(p))
	print("NATIVE_SITE_ROUTE ",JSON.stringify({"scene":source.scene,"results":rows,"surface_probes":samples,"obstruction_probes":obstacles,"errors":errors}))
	quit(0 if errors.is_empty() else 1)

func _trial(scene: Node3D,guide: Node3D,lane: Dictionary) -> Dictionary:
	var start := guide.to_global(_v(lane.start))
	var end := guide.to_global(_v(lane.goal))
	var axis := end-start
	axis.y=0.0
	var length := axis.length()
	var direction := axis.normalized()
	var hit := _ray(scene,start)
	var err: Array[String] = []
	var kind: String = lane.get("kind","coast")
	if hit.is_empty() or hit.normal.y < .85:
		return {"name":lane.name,"pass":false,"errors":["no suitable actual start surface"]}
	var rider := Rider.new()
	root.add_child(rider)
	if not OS.get_cmdline_user_args().has("--unassisted") and hit.collider is StaticBody3D and hit.collider.is_in_group(&"k316_north_rolling_contact_qa"):
		rider.rolling_contact_surface = hit.collider
	rider.reset_at(hit.position + Vector3.UP*.302)
	rider.velocity=Vector3.ZERO # Do not let the app’s default +Z spawn roll move the test start during settle.
	for i in 22: await _frame()
	if not rider.is_on_floor(): err.append("spawn support did not settle")
	rider.heading=direction
	rider.velocity=direction * float(lane.mps)
	var start_xz := Vector2(rider.global_position.x,rider.global_position.z)
	var axis_xz := Vector2(direction.x,direction.z)
	var along := 0.0
	var untimely_losses := 0
	var max_drop_streak := 0
	var drop_streak := 0
	var max_rise := -INF
	var drift := 0.0
	var stop := false
	var passed_end := false
	var deliberate_obstruction := false
	var intentional_air := false
	var catch_count := 0
	var peak_speed := 0.0
	var runout_ticks := 0
	var worst_external_ground_mm := -INF
	var losses: Array[Dictionary] = []
	var flags: Array[String] = []
	var body_names: Dictionary = {}
	var first_support_observation: Dictionary = {}
	var unsupported_surfaces: Array[String] = []
	var wheel_nodes: Array[MeshInstance3D] = []
	var wheel_points: Array[PackedVector3Array] = []
	for axle in ["F","R"]:
		for side in ["L","R"]:
			var wheel := rider.find_child("skateboard_wheel_" + axle + side + "_mesh",true,false) as MeshInstance3D
			if wheel == null or wheel.mesh == null:
				continue
			var points := PackedVector3Array()
			for j in wheel.mesh.get_surface_count():
				points.append_array(wheel.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
			wheel_nodes.append(wheel)
			wheel_points.append(points)
	var board_steps := 0.0
	var board_samples := 0
	var wheel_ray_misses := 0
	var min_nearest_tire_mm := INF
	var max_nearest_tire_mm := -INF
	var all_tires_over_5mm_samples := 0
	var prev_pose := rider.board_visual.global_basis.get_rotation_quaternion()
	for i in int(lane.get("ticks",640)):
		await _frame()
		var p := rider.global_position
		if not p.is_finite():
			err.append("nonfinite native rider pose")
			break
		var d := Vector2(p.x,p.z)-start_xz
		along = d.dot(axis_xz)
		drift = maxf(drift,absf(d.cross(axis_xz)))
		max_rise=maxf(max_rise,guide.to_local(p).y-.302)
		var support := _ray(scene,p,[rider.get_rid()])
		var floor_flag := rider.is_on_floor()
		var q := rider.board_visual.global_basis.get_rotation_quaternion()
		if i >= 20:
			board_steps=maxf(board_steps,rad_to_deg(prev_pose.angle_to(q)))
		prev_pose=q
		if i % 3 == 0 or not floor_flag:
			var tire_hits := 0
			var nearest := INF
			for j in wheel_nodes.size():
				var w := wheel_nodes[j]
				var c := w.global_position
				var wheel_ray := PhysicsRayQueryParameters3D.create(c + Vector3.UP*.23,c - Vector3.UP*.42,1,[rider.get_rid()])
				var ground := scene.get_world_3d().direct_space_state.intersect_ray(wheel_ray)
				if ground.is_empty():
					wheel_ray_misses += 1
					continue
				tire_hits += 1
				var plane_origin := w.to_local(ground.position)
				var plane_coeff: Vector3 = w.global_basis.transposed() * ground.normal
				for v: Vector3 in wheel_points[j]:
					nearest=minf(nearest, 1000.0 * plane_coeff.dot(v-plane_origin))
			if tire_hits==4:
				board_samples += 1
				min_nearest_tire_mm=minf(min_nearest_tire_mm,nearest)
				max_nearest_tire_mm=maxf(max_nearest_tire_mm,nearest)
				all_tires_over_5mm_samples += int(nearest>5.0)
		if not support.is_empty() and lane.has("must_stay_on_surface"):
			var must := String(lane.must_stay_on_surface)
			var actual := _label(support.collider)
			if must not in actual and actual not in unsupported_surfaces:
				unsupported_surfaces.append(actual)
		peak_speed = maxf(peak_speed, rider.velocity.length())
		if lane.get("paced_push",false) and not (kind=="brake" and along>=float(lane.brake_m)):
			rider.throttle = .12 if floor_flag and rider.velocity.length() < float(lane.mps) - .012 else 0.0
		var air_window: Array = lane.get("air_m",[])
		var permitted_air := air_window.size()==2 and along>=float(air_window[0]) and along<=float(air_window[1]) and catch_count==0
		if not floor_flag:
			if permitted_air:
				intentional_air=true
			else:
				untimely_losses+=1
				drop_streak+=1
				max_drop_streak=maxi(max_drop_streak,drop_streak)
				if losses.size()<30:
					losses.append({"tick":i,"along_m":along,"clearance_capsule_mm":1000.*(p.y-float(support.position.y)-.3) if not support.is_empty() else null,"vy_mps":rider.velocity.y})
		else: drop_streak=0
		if not support.is_empty() and floor_flag:
			var nm: String = _label(support.collider)
			body_names[nm]=int(body_names.get(nm,0))+1
			if not first_support_observation.has(nm):
				var pp: Vector3 = support.position
				first_support_observation[nm] = {"rider_xyz":[p.x,p.y,p.z],"support_xyz":[pp.x,pp.y,pp.z],"tick":i}
			if intentional_air and nm.contains(String(lane.get("catch","~impossible~"))):
				catch_count+=1
		if support.is_empty() and not permitted_air and "support absent" not in flags: flags.append("support absent")
		if not floor_flag and not permitted_air and not support.is_empty():
			worst_external_ground_mm = maxf(worst_external_ground_mm,1000.*(p.y-float(support.position.y)-.3))
		for j in rider.get_slide_collision_count():
			var col := rider.get_slide_collision(j)
			var who := str(col.get_collider().name)
			if col.get_normal().y < .75:
				if kind=="obstruction" and who.contains(String(lane.obstruction)):
					deliberate_obstruction=true
				elif who not in flags:
					flags.append("unexpected side contact: "+who)
		if kind=="obstruction" and deliberate_obstruction and rider.velocity.length()<.1:
			stop=true
			break
		if kind=="brake" and along>=float(lane.brake_m):
			rider.throttle=-1.0
			if rider.velocity.length()<.10 and floor_flag:
				stop=true
				break
		if along>=length:
			passed_end=true
			if kind=="coast" and floor_flag:
				runout_ticks+=1
				if runout_ticks>=3:break
			elif kind=="obstruction" or along>length+.05: break
	if peak_speed>float(lane.get("max_mps",100.0)):err.append("observed speed exceeded declared limit")
	if drift>float(lane.get("drift_max_m",.45)):err.append("lane drift beyond approved width")
	if kind=="obstruction":
		if not deliberate_obstruction or passed_end or not stop:err.append("real barrier was not a clean stop")
	elif kind=="brake":
		if not stop or passed_end or along<float(lane.brake_m):err.append("stopped outside recovery (or not at all)")
	elif not passed_end or runout_ticks<3: err.append("did not reach actual grounded runout")
	if lane.has("air_m") and not (intentional_air and catch_count>=3):err.append("no witnessed launch and stable catch")
	if lane.has("required_surfaces"):
		for name: String in lane.required_surfaces:
			var matched := false
			for key: String in body_names:
				matched = matched or name in key
			if not matched: err.append("missing actual rolling contact: "+name)
	if not unsupported_surfaces.is_empty():
		err.append("left actual continuous path collider: "+str(unsupported_surfaces))
	if lane.get("check_board",false) and (wheel_nodes.size()!=4 or board_samples==0 or wheel_ray_misses>0 or all_tires_over_5mm_samples>0):
		err.append("wheel support missed or all mapped tires lifted over 5mm")
	if untimely_losses > 0:err.append("unexpected ground flag dropout")
	err.append_array(flags)
	rider.queue_free()
	await _frame()
	return {"name":lane.name,"pass":err.is_empty(),"errors":err,"mps":lane.mps,"peak_mps":peak_speed,"kind":kind,"stopped":stop,"runout_ticks":runout_ticks,"distance_m":along,"goal_m":length,"drift_m":drift,
		"max_unplanned_floor_streak":max_drop_streak,"untimely_floor_losses":untimely_losses,"worst_capsule_clearance_mm":worst_external_ground_mm if is_finite(worst_external_ground_mm) else null,
		"max_site_surface_estimate_m":max_rise,"launch":intentional_air,"catch_ticks":catch_count,"deliberate_obstruction":deliberate_obstruction,"surfaces":body_names,"first_support_samples":first_support_observation,"losses":losses,"board_samples":board_samples,"tire_missing_rays":wheel_ray_misses,"tire_meshes":wheel_nodes.size(),
		"nearest_rendered_tire_plane_mm":[min_nearest_tire_mm,max_nearest_tire_mm] if board_samples else null,
		"all_tires_over_5mm_samples":all_tires_over_5mm_samples,"max_board_basis_step_deg_after_20_ticks":board_steps}

func _label(body: Node) -> String:
	return str(body.name) if str(body.name) != "Collision" else str(body.get_parent().name) + "/Collision"
