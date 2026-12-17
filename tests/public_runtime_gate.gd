extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var errors: Array[String] = []
	var lab = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(lab)
	for i in 40: await physics_frame
	var r: SkateRider = lab.rider
	if not is_instance_valid(r._board_render) or r._board_render.wheel_pose().size()!=4:
		errors.append("CC0 board and four wheels loaded from the checked-in GLB")
	else:
		var prior: PackedFloat32Array = r._board_render.wheel_pose()
		lab.touch_push=true
		for i in 32: await physics_frame
		if r._board_render.wheel_pose()==prior:
			errors.append("actual rider travel rotates the visible tyres")
	var cam: Camera3D = lab.camera
	if not lab.camera_ready or not cam.global_transform.is_finite():
		errors.append("public chase view initializes")
	var grade_cam := preload("res://scripts/skate_camera_orbit.gd").new()
	grade_cam.prime(Vector3.ZERO,Vector3.BACK)
	var pitched := grade_cam.step(Vector3.ZERO,Vector3(0,-.30901699,.95105652),1.0/60,false)
	if absf(pitched.y)>=.08 or absf(pitched.y)<.03:
		errors.append("bank grade eases")
	# Collision fixture: real pop at speed on a downhill bank, not a
	# comparison of two math formulas. Keep out-of-course reset out of it.
	lab.set_physics_process(false)
	var bank := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var floor := BoxShape3D.new()
	floor.size=Vector3(30,1.0,160)
	col.shape=floor
	bank.add_child(col)
	lab.add_child(bank)
	var origin:=Vector3(1700,25,0)
	var tilt:=Basis(Vector3.RIGHT,deg_to_rad(25.0))
	bank.transform=Transform3D(tilt,origin-tilt.y*.5)
	await physics_frame
	await physics_frame
	r.reset_at(origin+Vector3.UP*.4)
	for i in 24: await physics_frame
	var grounded := r.is_on_floor()
	r.velocity=Vector3.BACK.slide(tilt.y).normalized()*11.0
	r.jump_requested=true
	var left_floor := false
	for i in 12:
		await physics_frame
		left_floor=left_floor or not r.is_on_floor()
	if not grounded or not left_floor or absf(r.floor_snap_length-.35)>.001:
		errors.append("downhill pop must leave the bank and restore ordinary floor snap")
	var amount := .25
	for i in 60: r._rolling_steer(amount,10.0,1.0/60)
	var low_request:=r._steer_at_speed
	for i in 60: r._rolling_steer(amount,30.0,1.0/60)
	var high_request:=r._steer_at_speed
	if absf(low_request-amount)>.001 or high_request>=.18 or high_request<.1:
		errors.append("at speed small steering inputs should ease")
	print("PUBLIC_SKATELAB ",JSON.stringify({"errors":errors,"bank_pop":left_floor,"steer_low":low_request,"steer_fast":high_request,"camera_finite":cam.global_transform.is_finite(),"detailed_board":is_instance_valid(r._board_render)}))
	lab.free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
