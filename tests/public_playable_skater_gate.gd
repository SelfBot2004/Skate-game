extends SceneTree

var errors: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var lab = scene.instantiate()
	root.add_child(lab)
	if lab.rider.skater_preset != 0 or not lab.rider._prototype_visual.visible:
		errors.append("clean profile should retain the prototype rider")
	var option := lab.find_child("SkaterVisual", true, false) as OptionButton
	var expected := 4 if ResourceLoader.exists("res://models/skaters/trellis-laila.glb") else 3
	if option == null or option.item_count != expected:
		errors.append("settings did not expose all bundled visual choices")
		_finish(lab, 0)
		return
	if expected == 4 and option.get_item_text(3) != "Laila":
		errors.append("the third TRELLIS skater is not named Laila")
	var traces: Array = []
	var r: SkateRider
	for preset in expected:
		if preset:
			lab.free()
			await physics_frame
			lab = scene.instantiate()
			root.add_child(lab)
			if lab.rider.skater_preset != preset - 1:
				errors.append("previous skater selection did not reload")
			option = lab.find_child("SkaterVisual", true, false) as OptionButton
		_add_fixture(lab)
		r = lab.rider
		option.select(preset)
		option.item_selected.emit(preset)
		if r.skater_preset != preset or r._prototype_visual.visible != (preset == 0):
			errors.append("rider visual did not match preset %d" % preset)
		var cfg := ConfigFile.new()
		if cfg.load(lab.SETTINGS_PATH) != OK or cfg.get_value("game", "skater_preset", -1) != preset:
			errors.append("preset %d did not persist" % preset)
		await physics_frame
		r.throttle = 0
		r.steer = 0
		r.reset_at(Vector3(1200, .9, 0))
		var trace: Array = []
		var airtime_present := false
		var max_ankle_error := 0.0
		var max_sole_gap := 0.0
		var first_pelvis_y := 0.0
		var crouch_excursion := 0.0
		for tick in 145:
			if tick == 32: r.throttle = 0.85
			if tick == 45: r.steer = 0.32
			if tick == 59: r.steer = 0.0
			if tick == 71: r.jump_requested = true
			if tick == 117: r.throttle = -0.5
			await physics_frame
			trace.append([r.global_position, r.velocity, r.is_on_floor(), r.landings])
			airtime_present = airtime_present or (tick > 71 and r.airtime > .18)
			if r._trellis_visual != null:
				var vis = r._trellis_visual
				var rig: Skeleton3D = vis._rig
				rig.force_update_all_bone_transforms()
				if tick in [0, 70, 95, 140]:
					max_sole_gap = maxf(max_sole_gap, _sole_gap(vis, r.board_visual))
				if tick == 0: first_pelvis_y = rig.get_bone_pose_position(0).y
				crouch_excursion = maxf(crouch_excursion, absf(first_pelvis_y - rig.get_bone_pose_position(0).y))
				for side in [0, 1]:
					var bone_name := "ankle_l" if side == 0 else "ankle_r"
					var ankle := rig.get_bone_global_pose(rig.find_bone(bone_name)).origin
					max_ankle_error = maxf(max_ankle_error, ankle.distance_to(vis._feet[side]))
		print("PUBLIC_PLAYABLE_TRACE preset=", preset, " airtime=", airtime_present, " landings=", r.landings,
			" ankle_target_error=", max_ankle_error, " sole_gap=", max_sole_gap, " crouch=", crouch_excursion)
		if not airtime_present or r.landings < 1:
			errors.append("real jump and landing missing")
		if preset > 0 and (r._trellis_visual == null or max_ankle_error > .002 or max_sole_gap > .007 or crouch_excursion < .05):
			errors.append("visual preset %d did not pose or follow the board" % preset)
		traces.append(trace)
	for preset in range(1, expected):
		if traces[0] != traces[preset]:
			errors.append("cosmetic swap %d changed real rider position, velocity, or landings" % preset)
	option.select(0)
	option.item_selected.emit(0)
	if not r._prototype_visual.visible or r._trellis_visual != null:
		errors.append("switching back did not discard the active rig")
	_finish(lab, traces.size())

# CPU skin the lowest authored shoe vertices at several real physics poses.
# Count shoe points over the usable grip width, not toe/heel overhang.
func _sole_gap(visual: Node3D, board: Node3D) -> float:
	var rig: Skeleton3D = visual._rig
	var mesh := visual.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var arrays := mesh.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joint: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weight: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var minimum := Vector2(INF, INF)
	var pose: Array[Transform3D] = []
	for k in mesh.skin.get_bind_count():
		var index := mesh.skin.get_bind_bone(k)
		if index < 0:
			index = rig.find_bone(mesh.skin.get_bind_name(k))
		pose.append(rig.get_bone_global_pose(index) * mesh.skin.get_bind_pose(k))
	var visual_to_board := board.global_transform.affine_inverse() * visual.global_transform
	for i in points.size():
		var point := points[i]
		if point.y > 0.05:
			continue
		var deformed := Vector3.ZERO
		for j in range(4):
			if weight[4 * i + j] > 0.0:
				deformed += (pose[joint[4 * i + j]] * point) * weight[4 * i + j]
		deformed = visual_to_board * deformed
		if absf(deformed.x) <= .12 and absf(deformed.z) <= .26:
			var side := 0 if point.x < 0 else 1
			minimum[side] = minf(minimum[side], deformed.y)
	return maxf(absf(minimum.x + .164), absf(minimum.y + .164))

func _add_fixture(lab: Node) -> void:
	lab.set_physics_process(false)
	var fixture := StaticBody3D.new()
	var floor_mesh := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(100, 1, 100)
	floor_mesh.shape = floor_box
	fixture.add_child(floor_mesh)
	fixture.position = Vector3(1200, -0.5, 0)
	lab.add_child(fixture)

func _finish(lab: Node, samples: int) -> void:
	print("PUBLIC_PLAYABLE_SKATERS ", JSON.stringify({"styles":samples, "errors":errors}))
	lab.free()
	quit(0 if errors.is_empty() else 1)
