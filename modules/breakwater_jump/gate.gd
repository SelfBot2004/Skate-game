extends SceneTree
const Component = preload("component.tscn")
const Rider = preload("res://scripts/rider.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _frame() -> void:
	await physics_frame
	await process_frame

func _run() -> void:
	var course := Component.instantiate() as Node3D
	root.add_child(course)
	var ground := StaticBody3D.new()
	ground.position = Vector3(10,-0.50,0)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(62,1,20)
	c.shape = b
	ground.add_child(c)
	root.add_child(ground)
	for i in 4: await _frame()
	var state := course.get_world_3d().direct_space_state
	var rays := 0
	var missing := 0
	var error := 0.0
	for m: Array in [["launch_kicker",1.,0.,2.2,"LaunchRide"],["mega_landing",0.42,23.4,5.7,"CatchRide"]]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/breakwater_jump/%s/module.json" % m[0]))
		var profile: Array = d.ride_profile_xz_m
		for i in range(profile.size()-1):
			var a: Array = profile[i]
			var z: Array = profile[i+1]
			for t: float in [0.15,0.5,0.85]:
				for lateral: float in [-m[3],0.,m[3]]:
					var sample := Vector3(lerpf(a[0],z[0],t)+m[2],lerpf(a[1],z[1],t)*m[1],lateral)
					var hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(sample+Vector3.UP*7,sample-Vector3.UP,1,[ground.get_rid()]))
					rays += 1
					if hit.is_empty() or String(hit.collider.name) != m[4]:
						missing += 1
					else:
						error=maxf(error,absf(sample.y-hit.position.y))
	if missing != 0 or error > 0.012:
		failures.append("Collision profiles: missing=%d error=%.5f" % [missing,error])
	var middle := state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(7,4,0),Vector3(7,-1,0),1))
	if middle.is_empty() or middle.collider != ground:
		failures.append("Gap blocked overhead")
	var trials := []
	for x: float in [-14.,-15.,-16.]:
		for z: float in [-1.,0.,1.]:
			trials.append(await _ride(course,x,z))
	print("RIDEKIT_GATE ",JSON.stringify({"rays":rays,"missing":missing,"max_error_m":error,"gap_m":6.73243,"trials":trials,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

func _ride(course: Node3D,x:float,z:float) -> Dictionary:
	var rider := Rider.new()
	root.add_child(rider)
	rider.reset_at(Vector3(x,.38,z))
	rider.heading = Vector3.RIGHT
	rider.velocity = Vector3.RIGHT*3.
	rider.throttle = 1.
	var airticks := 0
	var start_speed := 0.
	var launch_velocity := Vector3.ZERO
	var face_hits := 0
	var flight_started := false
	var caught := false
	var finished := false
	var land_at := Vector3.ZERO
	var last := Vector3.ZERO
	for i in range(650):
		await _frame()
		var p := rider.global_position
		if p.x>4.3 and p.x<12 and not rider.is_on_floor():
			if not flight_started:
				start_speed=rider.velocity.length()
				launch_velocity=rider.velocity
			flight_started=true
		if flight_started and not caught:
			for j in rider.get_slide_collision_count():
				if rider.get_slide_collision(j).get_collider() == course.get_node("CatchFront"):
					face_hits += 1
			if not rider.is_on_floor(): airticks += 1
			elif p.x>11.078 and p.x<23.4 and p.y>.75:
				for j in rider.get_slide_collision_count():
					var contact := rider.get_slide_collision(j)
					if contact.get_collider() == course.get_node("CatchRide") and contact.get_normal().y > 0.8:
						land_at=p
						caught=true
		if p.x>31. and p.y<.5 and rider.is_on_floor():
			finished=true
			break
		last=p
	if not (flight_started and caught and finished):
		failures.append("Ride failed x=%.1f z=%.1f at %s" % [x,z,last])
	var exit_deg := rad_to_deg(atan2(launch_velocity.y,launch_velocity.x))
	if face_hits != 0 or absf(exit_deg - 32.0) > 2.0:
		failures.append("Launch must follow ramp angle and miss catch fascia")
	var row := {"start_x_m":x,"z_m":z,"takeoff_speed_mps":start_speed,"takeoff_v":[launch_velocity.x,launch_velocity.y,launch_velocity.z],"catch_face_contacts":face_hits,"airborne_watch_samples":airticks, "controller_reported_airtime_s":rider.last_airtime,"catch_xyz_m":[land_at.x,land_at.y,land_at.z],"actual_catch":caught,"grounded_runout":finished,"landing_quality":String(rider.last_landing_quality)}
	rider.queue_free()
	await _frame()
	return row
