extends SceneTree
var issues: Array[String] = []
var samples: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func frame() -> void:
	await physics_frame
	await process_frame

func _run() -> void:
	var scene := load("res://examples/map_assets/breakwater_practice.tscn") as PackedScene
	if scene == null:
		push_error("Missing or invalid practice scene")
		quit(1)
		return
	var view = scene.instantiate()
	root.add_child(view)
	current_scene = view
	for i in range(4):
		await frame()
	if view.get_script() == null or not is_instance_valid(view.rider) or not is_instance_valid(view.practice_bank):
		push_error("Dock practice did not load")
		quit(1)
		return
	var r: SkateRider = view.rider
	var center: Vector3 = view.practice_bank.global_position
	var state: PhysicsDirectSpaceState3D = r.get_world_3d().direct_space_state
	# Verify both bank approaches, both rounded slopes, and the deck seam.
	for x: float in [-13.0, -11.5, -10.65, -8.9, -7.5, -4.5, -1.0, -0.30, 0.0, 0.30, 1.0, 4.5, 7.5, 8.9, 10.65, 13.0, 15.0]:
		var p := center + Vector3(x, 0.0, 0.0)
		var probe := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p - Vector3.UP, 1, [r.get_rid()])
		var hit := state.intersect_ray(probe)
		if hit.is_empty():
			issues.append("Missing collision at %.2f" % x)
			continue
		var h: float = hit.position.y
		if (absf(x) < 1.0 and absf(h-(center.y+2.4263)) > 0.025) or (absf(x) > 10.64 and absf(h-center.y) > 0.035):
			issues.append("Incorrect runout or deck height at %.2f: %.3f" % [x,h])
		if h > 3.0:
			issues.append("Unexpected obstruction at %.2f" % x)
		samples.append({"x":x,"y":h,"collider":String(hit.collider.name)})
	# Start on the real approach and use the same push / brake path as touch input.
	view._spawn(0)
	var max_y := -10.0
	var crossed := false
	var dropped := false
	var last_x: float = r.global_position.x
	var crest_loss_frames := 0
	for i in range(440):
		view.touch_push = true
		await frame()
		var p := r.global_position
		if not p.is_finite():
			issues.append("Non-finite rider position")
			break
		max_y = maxf(max_y,p.y)
		if absf(p.x-center.x)<1.4 and not r.is_on_floor():
			crest_loss_frames += 1
		if p.x > center.x + 1.0:
			crossed = true
		if crossed and p.x > center.x + 10.88 and p.y < 0.6 and r.is_on_floor():
			dropped = true
			break
		last_x = p.x
	if not crossed or not dropped or max_y < 2.65:
		issues.append("Approach failed to clear and ride out: %.2f / %.2f" % [last_x,max_y])
	view.touch_push = false
	view.touch_brake = true
	var exit_speed := r.velocity.length()
	for i in range(30):
		await frame()
	if r.velocity.length() >= exit_speed:
		issues.append("Brake did not slow the rider after the runout")
	view.touch_brake = false
	view._spawn(1)
	for i in range(3):
		await frame()
	if r.global_position.y < 2.65:
		issues.append("Deck restart is not supported")
	if not view._outside_lab(Vector3(0,-20,0)):
		issues.append("Out-of-bounds did not trip")
	# Traverse in the other direction using the same public controller and a
	# slower east-approach spawn. No velocity injection after the approach.
	r.reset_at(center + Vector3(12.15, 0.37, 0.0))
	r.heading = Vector3.LEFT
	r.velocity = Vector3.LEFT * 2.0
	view.touch_push = true
	var west_crossed := false
	var west_rollout := false
	for i in range(480):
		await frame()
		var local_x: float = r.global_position.x - center.x
		if local_x < -1.0:
			west_crossed = true
		if west_crossed and local_x < -10.65 and r.global_position.y < .6 and r.is_on_floor():
			west_rollout = true
			break
	view.touch_push = false
	if not west_rollout:
		issues.append("East approach did not ride through the west exit")
	var menu_ok := false
	var go_back := _button(view, "Ramp lab")
	if go_back == null:
		issues.append("Missing Ramp lab button")
	else:
		go_back.pressed.emit()
		for i in range(5):
			await frame()
		var lab := current_scene
		if lab == null or lab.scene_file_path != "res://main.tscn":
			issues.append("Ramp lab button did not return to the original lab")
		else:
			var enter := _button(lab, "Dock practice")
			if enter == null:
				issues.append("Missing Dock practice button")
			else:
				enter.pressed.emit()
				for i in range(5):
					await frame()
				menu_ok = current_scene != null and current_scene.scene_file_path == "res://examples/map_assets/breakwater_practice.tscn"
				if not menu_ok:
					issues.append("Dock practice button did not reopen the map")
	print("BREAKWATER_PRACTICE ", JSON.stringify({"errors":issues, "ray_probes":samples, "crossed_deck":crossed,"reached_runout":dropped,"west_runout":west_rollout,"menu_roundtrip":menu_ok,"max_rider_y":max_y,"crest_airborne_frames":crest_loss_frames}))
	quit(0 if issues.is_empty() else 1)

func _button(parent: Node, label: String) -> Button:
	for child in parent.get_children():
		if child is Button and child.text == label:
			return child as Button
		var found := _button(child, label)
		if found != null:
			return found
	return null
