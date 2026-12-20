extends SceneTree
## Calibration only. No production map or character settings are modified.
const Rider := preload("res://scripts/rider.gd")
const WIDTH := 7.0
const LENGTH := 36.0
const MAX_SAMPLES := 180
var root3: Node3D
var body: StaticBody3D
var mode: String
var issues: Array = []

func _initialize() -> void:
	call_deferred("run")

func step() -> void:
	await physics_frame
	await process_frame

func support(at: Vector3, excluded: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP*2.,1,excluded)
	return root3.get_world_3d().direct_space_state.intersect_ray(q)

func height(x: float,z: float) -> float:
	if mode == "graded_grid":
		return x*.012-absf(z)*.022
	if mode == "grade_only_grid":
		return x*.012
	if mode == "crossfall_left_grid":
		return x*.012-z*.022
	if mode == "crossfall_right_grid":
		return x*.012+z*.022
	if mode == "crown_only_grid":
		return -absf(z)*.022
	return 0.

func make_support() -> int:
	body = StaticBody3D.new()
	body.name = "ABOnlyPavement"
	body.collision_mask = 0
	root3.add_child(body)
	var faces := PackedVector3Array()
	var nx := 1 if mode=="flat_two" else 144
	var nz := 1 if mode=="flat_two" else 2
	for ix in nx:
		for iz in nz:
			var x0 := LENGTH*ix/nx
			var x1 := LENGTH*(ix+1)/nx
			var z0 := WIDTH*iz/nz-WIDTH*.5
			var z1 := WIDTH*(iz+1)/nz-WIDTH*.5
			var a := Vector3(x0,height(x0,z0),z0)
			var b := Vector3(x1,height(x1,z0),z0)
			var c := Vector3(x0,height(x0,z1),z1)
			var d := Vector3(x1,height(x1,z1),z1)
			faces.append_array(PackedVector3Array([a,b,c,b,d,c]))
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(faces)
	var n := CollisionShape3D.new()
	n.shape = sh
	body.add_child(n)
	return faces.size()/3

func ride(dir: float, speed: float, lateral: float) -> Dictionary:
	var p := Vector3(7. if dir>0 else 29.,0.,lateral)
	var h := support(p)
	if h.is_empty() or h.collider != body:
		issues.append("wrong spawn owner")
		return {}
	var r := Rider.new()
	root.add_child(r)
	r.reset_at(h.position+Vector3.UP*.302)
	r.velocity=Vector3.ZERO
	for i in 24:
		await step()
	if not r.is_on_floor():
		issues.append("unsettled spawn")
	r.heading = Vector3(dir,0,0)
	r.velocity = r.heading.slide(h.normal).normalized()*speed
	var owner_fail := 0
	var side := 0
	var drops: Array = []
	var samples := 0
	for i in MAX_SAMPLES:
		var before := r.is_on_floor()
		await step()
		var at := r.global_position
		var floor_h := support(at,[r.get_rid()])
		var exact_owner: bool = not floor_h.is_empty() and floor_h.collider == body
		if not exact_owner:
			owner_fail += 1
		if r.is_on_wall():
			side += 1
		if not r.is_on_floor():
			drops.append({"tick":i,"from_floor":before,"exact_owner":exact_owner,"pose":[at.x,at.y,at.z]})
		samples += 1
		if absf(at.x - p.x) >= 6.:
			break
	r.queue_free()
	await step()
	if owner_fail != 0 or side != 0:
		issues.append("support ownership or side collision invalid")
	return {"dir":dir,"initial_speed_m_s":speed,"offset":lateral,"ticks":samples,"owner_failures":owner_fail,"side_ticks":side,"drops":drops}

func run() -> void:
	root3=Node3D.new()
	root.add_child(root3)
	var results: Dictionary = {}
	var profiles := ["flat_two","flat_grid","graded_grid"]
	if OS.get_environment("E03_SPLIT_GRADE_CROWN") == "1":
		profiles = ["flat_grid","grade_only_grid","crown_only_grid","graded_grid"]
	if OS.get_environment("E03_SPLIT_GRADE_CROWN") == "ridge":
		profiles = ["crossfall_left_grid","crossfall_right_grid","graded_grid"]
	for m in profiles:
		mode=m
		var triangles := make_support()
		for i in 3:
			await step()
		var rays := 0
		for x in [1.,6.,7.,12.,18.,24.,29.,31.,35.]:
			for z in [-2.,-1.505,0.,1.505,2.]:
				var hit := support(Vector3(x,height(x,z),z))
				if hit.is_empty() or hit.collider != body or absf(hit.position.y-height(x,z))>.0001:
					issues.append("incorrect calibration ray")
				rays += 1
		var trials: Array = []
		for dir: float in [-1.,1.]:
			for speed: float in [2.17,4.15]:
				for lateral: float in [-1.505,0.,1.505]:
					trials.append(await ride(dir,speed,lateral))
		results[m]={"triangles":triangles,"preflight_rays":rays,"trials":trials}
		body.queue_free()
		for i in 3:
			await step()
	print("E03_SYNTHETIC_SUPPORT_AB ",JSON.stringify({"engine":Engine.get_version_info().string,"fixed_hz":Engine.physics_ticks_per_second,"results":results,"issues":issues}))
	quit(0 if issues.is_empty() else 1)
