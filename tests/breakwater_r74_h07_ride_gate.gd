extends SceneTree
## Closed QA only; uses existing scene's site surface, never creates a test slab.
## One documented southbound direction for stunt. West bypass tested both ways.
const Rider := preload("res://scripts/rider.gd")
const SCENE := "res://examples/breakwater_r74/BreakwaterR74H07QAPreview.tscn"
var issues: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _frame() -> void:
	await physics_frame
	await process_frame

func _run() -> void:
	var path := SCENE
	var args := OS.get_cmdline_user_args()
	var dense := false
	for arg in args:
		if arg == "--dense":
			dense = true
		elif arg.begins_with("res://"):
			path = arg
		else:
			printerr("Expected --dense or a res:// scene, got: " + arg)
			quit(2)
			return
	if not ResourceLoader.exists(path, "PackedScene"):
		printerr("Missing closed H07 scene: " + path)
		quit(2)
		return
	var packed := load(path) as PackedScene
	if packed == null:
		printerr("Closed H07 scene failed to load: " + path)
		quit(2)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await _frame()
	var stage := scene.get_node_or_null("T34Site/T34StepUp") as Node3D
	if stage == null:
		printerr("Missing actual T34Site/T34StepUp")
		quit(2)
		return
	for named in ["T34Launch","T34Landing","T34CatchFace","T34LaunchFace"]:
		if not stage.has_node(named):
			printerr("Missing fixture child %s" % named)
			quit(2)
			return
	var runs: Array[Dictionary] = []
	# An outside start tests the surveyed macro → transition → pad path.
	var speeds: Array[float] = [4.0,4.5,5.0]
	if dense:
		speeds.clear()
		for i in 13:
			speeds.append(3.75 + i * .125)
	for speed: float in speeds:
		for z: float in [-0.7,0.0,0.7]:
			var row := await _trial(stage,speed,z,1,false,false)
			runs.append(row)
			_validate(row)
	var braking := await _trial(stage,5.0,0.0,1,false,true)
	_validate(braking)
	var bypass: Array[Dictionary] = []
	for direction: int in [1,-1]:
		for z: float in [2.15,2.5,2.85]:
			var row := await _trial(stage,3.0,z,direction,true,false)
			bypass.append(row)
			_validate(row)
	print("T34_H07_RIDE ",JSON.stringify({"issues":issues,"runs":runs,"bypass":bypass,"brake":braking,"scene":path,
		"dense":dense,"stunt_direction":"local +X only, world south; no evidence of signed route release"}))
	quit(0 if issues.is_empty() else 1)

func _validate(row: Dictionary) -> void:
	if not row.ok:
		issues.append("%s direction %d speed %.1f z %.2f: %s" % [row.kind,row.direction,row.speed,row.z_m,str(row.violations)])

func _trial(stage: Node3D,speed: float,lateral: float,direction: int,bypass: bool,brake: bool) -> Dictionary:
	var start_x := -5.75 if direction > 0 else 9.75
	var goal_x := 9.58 if direction > 0 else -5.58
	var key := "bypass" if bypass else ("brake" if brake else "transfer")
	var violations: Array[String] = []
	var p := stage.to_global(Vector3(start_x,0.0,lateral))
	var start_hit := stage.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0,p - Vector3.UP,1))
	if start_hit.is_empty() or start_hit.normal.y < .9:
		return {"kind":key,"direction":direction,"speed":speed,"z_m":lateral,"ok":false,"violations":["no sensible actual support beneath outside start"]}
	var rider := Rider.new()
	root.add_child(rider)
	var travel := stage.global_basis.x.normalized() * float(direction)
	rider.reset_at(start_hit.position + Vector3.UP*.302)
	for i in 20: await _frame()
	if not rider.is_on_floor():
		violations.append("unsupported spawn after settling")
	rider.heading = travel
	rider.velocity = travel * speed
	var caught := false
	var settled_catch_x := -1.0
	var settled_catch_frames := 0
	var grounded_deck := 0
	var launched := false
	var takeoff_x := 0.0
	var stop := false
	var exit := false
	var front_hits := 0
	var wall_frames := 0
	var unexpected_loss := 0
	var outside_pad_streak := 0
	var worst_streak := 0
	var max_cross_track_m := 0.0
	var catch_x := 0.0
	var last_x := start_x
	var peak_y := 0.0
	var entered_pad := false
	var left_pad := false
	var max_empty_ground_rays := 0
	var start_y: float = start_hit.position.y
	var launch_contact := false
	var gap_overflight := false
	var unexpected_contacts: Array[String] = []
	var unplanned_losses: Array[Dictionary] = []
	var catch_trace: Array[Dictionary] = []
	var max_post_catch_lift_mm := 0.0
	var post_catch_early_air_ticks := 0
	for i in 450:
		await _frame()
		var pos := rider.global_position
		if not pos.is_finite():
			violations.append("non-finite rider coordinates")
			break
		var q := stage.to_local(pos)
		last_x = q.x
		peak_y = maxf(peak_y,q.y)
		max_cross_track_m = maxf(max_cross_track_m,absf(q.z-lateral))
		if absf(q.z-lateral) > (.28 if bypass else .52):
			violations.append("departed its separated lane")
			break
		if q.x >= -4.0 and q.x <= 8.0:
			entered_pad = true
		if entered_pad and (q.x > 8.0 if direction > 0 else q.x < -4.0):
			left_pad = true
		if not bypass and launch_contact and q.x>1.0 and q.x<3.25 and not rider.is_on_floor():
			if not launched: takeoff_x=q.x
			launched=true
			if q.x>=1.15 and q.x<1.8: gap_overflight=true
		if rider.is_on_wall(): wall_frames += 1
		var intentional_air := launched and not caught and q.x>1.0 and q.x<3.25
		if not rider.is_on_floor() and not intentional_air:
			unexpected_loss += 1
			outside_pad_streak += 1
			worst_streak = maxi(worst_streak,outside_pad_streak)
		else:
			outside_pad_streak=0
		var check := PhysicsRayQueryParameters3D.create(pos + Vector3.UP*.15,pos - Vector3.UP*1.2,1,[rider.get_rid()])
		var support := stage.get_world_3d().direct_space_state.intersect_ray(check)
		if support.is_empty(): max_empty_ground_rays += 1
		if caught and not rider.is_on_floor() and q.x >= 1.8 and q.x <= 3.0:
			post_catch_early_air_ticks += 1
			if not support.is_empty() and support.collider == stage.get_node("T34Landing"):
				max_post_catch_lift_mm = maxf(max_post_catch_lift_mm, 1000.0 * (pos.y - support.position.y - .3))
		if caught and rider.is_on_floor() and not support.is_empty() and support.collider == stage.get_node("T34Landing") and q.x >= 1.8 and q.x <= 3.0:
			grounded_deck += 1
			if grounded_deck == 1 and settled_catch_x < 0.0:
				settled_catch_x = q.x
			settled_catch_frames = maxi(settled_catch_frames,grounded_deck)
		else:
			grounded_deck=0
		if not rider.is_on_floor() and not intentional_air and unplanned_losses.size() < 30:
			unplanned_losses.append({"tick":i,"x_m":q.x,"z_m":q.z,"y_m":q.y,
				"vy_mps":rider.velocity.y,"capsule_height_above_ground_mm":
					1000.0 * (pos.y - float(support.position.y) - .3) if not support.is_empty() else null})
		var contact_rows: Array[Dictionary] = []
		for j in range(rider.get_slide_collision_count()):
			var hit := rider.get_slide_collision(j)
			var col := hit.get_collider()
			if col == stage.get_node("T34CatchFace") or col == stage.get_node("T34LaunchFace"):
				front_hits+=1
			if col == stage.get_node("T34Launch") and hit.get_normal().y>.85:
				launch_contact = true
			if launched and col == stage.get_node("T34Landing") and hit.get_normal().y>.85:
				if not caught:catch_x=q.x
				caught = true
			if col != null and not bypass and q.x >= 1.55 and q.x <= 2.40:
				var hit_n := hit.get_normal()
				var hit_p := stage.to_local(hit.get_position())
				contact_rows.append({"node":str(col.name),"normal_y":hit_n.y,"hit_local_x_m":hit_p.x,"hit_local_y_m":hit_p.y})
			if hit.get_normal().y < .75 and col != null and str(col.name) not in unexpected_contacts:
				unexpected_contacts.append(str(col.name))
		if not bypass and q.x >= 1.55 and q.x <= 2.40:
			var fn := rider.get_floor_normal()
			catch_trace.append({"tick":i,"x_m":q.x,"y_m":q.y,"vy_mps":rider.velocity.y,"floor":rider.is_on_floor(),
				"floor_normal":[fn.x,fn.y,fn.z],"contacts":contact_rows})
		if brake and q.x>5.5:
			rider.throttle = -1.0
			if rider.velocity.length() < .1 and rider.is_on_floor():
				stop = q.x < 8.0
				break
		if (q.x>goal_x if direction>0 else q.x<goal_x) and rider.is_on_floor():
			exit=true
			break
	if not entered_pad: violations.append("missed reserved pad")
	if not brake and not (left_pad and exit):
		violations.append("did not roll past site transition into macro terrain")
	if brake and not stop: violations.append("brake overran the clear runout or did not stop")
	if bypass and (launch_contact or caught or launched or peak_y > .45):
		violations.append("bypass reached stunt or rose unexpectedly")
	if not bypass and not (caught and gap_overflight and settled_catch_frames >= 3):
		violations.append("no witnessed takeoff-gap-catch sequence")
	if wall_frames or front_hits or not unexpected_contacts.is_empty():
		violations.append("unexpected front/side obstruction")
	if max_empty_ground_rays:
		violations.append("missing underlying support at sampled locations")
	# Do not reinterpret single-tick floor classification without evidence.
	# The gate is strict; report original loss counts/streak independently.
	if unexpected_loss: violations.append("unexpected ground flag dropout")
	rider.queue_free()
	await _frame()
	return {"ok":violations.is_empty(),"violations":violations,"kind":key,"speed":speed,"z_m":lateral,"direction":direction,
		"start_surface_y_m":start_y,"last_x_m":last_x,"entered_pad":entered_pad,"left_pad":left_pad,"runout_exit":exit,"stop":stop,
		"takeoff_x_m":takeoff_x,"gap_overflight":gap_overflight,"catch_x_m":catch_x,"caught":caught,"settled_deck_x_m":settled_catch_x,"settled_deck_consecutive_ticks":settled_catch_frames,"peak_site_y_m":peak_y,
		"worst_lane_drift_m":max_cross_track_m,"front_hits":front_hits,"wall_frames":wall_frames,"obstruction_names":unexpected_contacts,
		"post_catch_early_air_ticks":post_catch_early_air_ticks,"max_post_catch_lift_mm":max_post_catch_lift_mm,"catch_trace":catch_trace,"unplanned_losses":unplanned_losses,"unexpected_ground_flags":unexpected_loss,"longest_unexpected_streak_ticks":worst_streak,"empty_ground_rays":max_empty_ground_rays}
