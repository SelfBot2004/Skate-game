extends SceneTree
const SITE := preload("T34StepUp.tscn")
const Rider := preload("res://scripts/rider.gd")
var issues: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _frame() -> void:
	await physics_frame
	await process_frame

func _run() -> void:
	var stage := SITE.instantiate() as Node3D
	root.add_child(stage)
	var pad := StaticBody3D.new()
	var sh := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(20,1,8)
	sh.shape = bx
	pad.position = Vector3(2,-.5,0)
	pad.add_child(sh)
	root.add_child(pad)
	for i in 3: await _frame()
	var space := stage.get_world_3d().direct_space_state
	var max_error := 0.0
	var n := 0
	for i in range(0,109):
		var x := 0.008 + i*.05
		var expected := 0.
		if x < 1.15: expected=.25*pow(x/1.15,2)
		elif x>=1.8 and x<=3: expected=.35
		elif x>3:
			var t := (x-3)/2.5
			expected=.35*(1-3*t*t+2*t*t*t)
		for z: float in [-1.35,0.,1.35]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,2,z),Vector3(x,-1,z),1))
			if hit.is_empty(): issues.append("missing surface")
			else: max_error=maxf(max_error,absf(hit.position.y-expected))
			n+=1
	if max_error > 0.003: issues.append("height deviation %.4f" % max_error)
	var runs := []
	for speed: float in [4.,4.5,5.]:
		for z: float in [-.7,0.,.7]:
			runs.append(await _trial(stage,speed,z,false,false))
	var bypass := await _trial(stage,3.0,2.5,true,false)
	var stop := await _trial(stage,5.0,0.0,false,true)
	if not stop.stopped_inside or not stop.catch_contact: issues.append("Brake overran the 5m recovery")
	if not bypass.grounded_exit or bypass.catch_contact: issues.append("Side bypass not isolated/rollable")
	for row: Dictionary in runs:
		if not row.catch_contact or not row.grounded_exit or row.front_hits>0:
			issues.append("Transfer did not produce a clear catch and ride-out: %s" % str(row))
	print("T34_GATE ",JSON.stringify({"issues":issues,"max_error_m":max_error,"rays":n,"runs":runs,"bypass":bypass,"braking":stop}))
	quit(0 if issues.is_empty() else 1)

func _trial(stage: Node3D,speed: float,z:float,bypass:bool,brake:bool) -> Dictionary:
	var r := Rider.new()
	root.add_child(r)
	r.reset_at(Vector3(-3.8,.34,z))
	r.heading=Vector3.RIGHT
	r.velocity = Vector3.RIGHT*speed
	var caught := false
	var airborne := false
	var stopped := false
	var exit := false
	var front := 0
	var catch_x := 0.
	var last_x := -3.8
	for i in range(380):
		await _frame()
		var p := r.position
		last_x=p.x
		if p.x>1.05 and p.x<3.25 and not r.is_on_floor(): airborne=true
		for c in range(r.get_slide_collision_count()):
			var hit := r.get_slide_collision(c)
			if hit.get_collider() == stage.get_node("T34CatchFace"):
				front+=1
			if airborne and hit.get_collider() == stage.get_node("T34Landing") and hit.get_normal().y>.85:
				if not caught:catch_x=p.x
				caught = true
		if brake and p.x>5.5:
			r.throttle = -1.0
			if r.velocity.length() < .10 and r.is_on_floor() and p.x<8.0:
				stopped=true
				break
		if p.x>7.95 and p.y<.5 and r.is_on_floor():
			exit=true
			break
	var result := {"spawn_mps":speed,"z_m":z,"catch_contact":caught,"catch_x_m":catch_x,"grounded_exit":exit,"last_x_m":last_x,"front_hits":front,"ground_bypass":bypass,"stopped_inside":stopped}
	r.queue_free()
	await _frame()
	return result
