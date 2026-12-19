extends SceneTree
## Actual rider with the closed E01 surface explicitly nominated for 3 mm recontact.
## Closed preview only: no HGVs, crossing release or wheel-input calibration.
const Rider := preload("res://scripts/rider.gd")

var enable_recontact := true

func _initialize() -> void:
	call_deferred("_run")

func frame() -> void:
	await physics_frame
	await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	enable_recontact = not args.has("--control")
	var speeds: Array[float] = [3.0, 5.0]
	if args.has("--extended"):
		speeds = [3.0, 4.0, 5.0, 6.0]
	var uri := "res://examples/breakwater_r74/BreakwaterR74ExpandedQA.tscn"
	for arg in args:
		if arg.begins_with("res://"):
			uri = arg
	var packed := load(uri) as PackedScene
	if packed==null:
		printerr("Missing closed E01 test scene")
		quit(2)
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	var road = scene.get_node("Street")
	var runs: Array[Dictionary] = []
	var failures := 0
	for reverse: bool in [false, true]:
		for offset: float in [-1.25, 1.25]:
			for speed: float in speeds:
				var result := await ride(road, reverse, offset, speed)
				runs.append(result)
				failures += int(not result.passed)
	print("EXPANDED_E01_RIDE ", JSON.stringify({"failures":failures,"runs":runs,"rolling_recontact_enabled":enable_recontact}))
	quit(1 if failures else 0)

func ride(road: Node3D, reverse: bool, offset: float, speed: float) -> Dictionary:
	var start_s := 47.4 if reverse else 21.0
	var brake_s := 24.5 if reverse else 44.4
	var start: Vector3 = road.sample_position(start_s, offset, road.road_height(start_s,offset) + 0.302)
	var brake: Vector3 = road.sample_position(brake_s, offset, road.road_height(brake_s,offset) + 0.30)
	var chord := brake-start
	chord.y = 0.0
	var direction := chord.normalized()
	var r := Rider.new()
	root.add_child(r)
	if enable_recontact:
		r.rolling_contact_surface = road.get_node("E01 | crowned freight carriageway/Collision")
	r.reset_at(start)
	for i in 20:
		await frame()
	var settled := r.is_on_floor()
	r.heading = direction
	r.velocity = direction * speed
	var airborne := 0
	var off_pave := 0
	var walls := 0
	var progress := 0.0
	var crossed := false
	var stopped := false
	for i in 770:
		await frame()
		var p := r.global_position
		progress = direction.dot(p-start)
		if not p.is_finite(): break
		if not r.is_on_floor(): airborne+=1
		if r.is_on_wall(): walls+=1
		var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP*.3, p - Vector3.UP*1.5, 1, [r.get_rid()])
		var floor_hit := r.get_world_3d().direct_space_state.intersect_ray(query)
		if floor_hit.is_empty() or not str(floor_hit.collider.get_parent().name).begins_with("E01 |"):
			off_pave+=1
		if progress >= chord.length():
			crossed = true
			r.throttle = -1.0
			if r.velocity.length() < .09 and r.is_on_floor():
				stopped = true
				break
	r.queue_free()
	await frame()
	return {"reverse":reverse,"offset_m":offset,"initial_mps":speed,"passed":settled and crossed and stopped and airborne == 0 and walls == 0 and off_pave == 0,
		"ground_losses":airborne,"wall_contacts":walls,"off_road_frames":off_pave,"stopped":stopped,"distance_m":progress}
