extends SceneTree
## Calibration only. No production map or character settings are modified.
const Rider := preload("res://scripts/rider.gd")
const WIDTH := 7.0
const LENGTH := 36.0
const MAX_SAMPLES := 180
var root3: Node3D
var body: StaticBody3D
var mode: String
var origin_offset := Vector3.ZERO
var bake_offset := false
var matched_query := false
var query_baked: StaticBody3D
var query_rid: RID
var query_actor: RID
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
	if mode in ["dense_crown_sharp","dense_crown_round_50mm","dense_crown_round_150mm"]:
		var w := .05 if mode == "dense_crown_round_50mm" else .15
		var a := absf(z)
		if mode != "dense_crown_sharp" and a < w:
			a = .5 * (w + a*a/w)
		return x*.012-a*.022
	if mode in ["graded_grid", "ridge_alt_diagonal", "ridge_reverse_order"]:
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
	body.position = Vector3.ZERO if bake_offset else origin_offset
	body.collision_mask = 0
	root3.add_child(body)
	var faces := PackedVector3Array()
	var nx := 1 if mode=="flat_two" else 144
	var nz := 1 if mode=="flat_two" else 2
	var transverse := PackedFloat32Array()
	if mode.begins_with("dense_crown_"):
		transverse = PackedFloat32Array([-3.5,-.15,-.10,-.05,-.025,0.,.025,.05,.10,.15,3.5])
		nz = transverse.size() - 1
	for ix in nx:
		for iz in nz:
			var x0 := LENGTH*ix/nx
			var x1 := LENGTH*(ix+1)/nx
			var z0 := WIDTH*iz/nz-WIDTH*.5
			var z1 := WIDTH*(iz+1)/nz-WIDTH*.5
			if not transverse.is_empty():
				z0 = transverse[iz]
				z1 = transverse[iz+1]
			var a := Vector3(x0,height(x0,z0),z0)
			var b := Vector3(x1,height(x1,z0),z0)
			var c := Vector3(x0,height(x0,z1),z1)
			var d := Vector3(x1,height(x1,z1),z1)
			if mode == "ridge_alt_diagonal":
				faces.append_array(PackedVector3Array([a,b,d,a,d,c]))
			else:
				faces.append_array(PackedVector3Array([a,b,c,b,d,c]))
	if mode == "ridge_reverse_order":
		var reversed := PackedVector3Array()
		for i in range(faces.size() - 3, -1, -3):
			reversed.append_array(PackedVector3Array([faces[i],faces[i+1],faces[i+2]]))
		faces = reversed
	# Fractional grid coordinates and the integer XZ shifts are exactly
	# representable in both encodings in this fixture.
	if bake_offset:
		for k in faces.size():
			faces[k] += origin_offset
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(faces)
	var n := CollisionShape3D.new()
	n.shape = sh
	body.add_child(n)
	if matched_query:
		query_baked = StaticBody3D.new()
		query_baked.name = "ABEncodingOnlyPavement"
		query_baked.collision_layer = 2
		query_baked.collision_mask = 0
		root3.add_child(query_baked)
		var placed := faces.duplicate()
		for k in placed.size(): placed[k] += origin_offset
		var alt_shape := ConcavePolygonShape3D.new()
		alt_shape.set_faces(placed)
		var alt_col := CollisionShape3D.new()
		alt_col.shape = alt_shape
		query_baked.add_child(alt_col)
	return faces.size()/3

func observed_sweep(r: Rider, at: Transform3D, delta: Vector3) -> Dictionary:
	var q := PhysicsTestMotionParameters3D.new()
	q.from = at
	q.motion = delta
	q.margin = r.safe_margin
	var result := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(r.get_rid(), q, result):
		return {"hit":false}
	var n := result.get_collision_normal()
	return {"hit":true,"owner":result.get_collider()==body,
		"normal":[n.x,n.y,n.z],"travel_m":result.get_travel().length()}

# Independent kinematic query RID uses the stock capsule resource, but
# has no collision layer and never runs a movement solver.
func pair_sample(at:Transform3D,delta:Vector3,margin:float,recovery:bool,layer:int) -> Array:
	PhysicsServer3D.body_set_collision_mask(query_rid,layer)
	var q:=PhysicsTestMotionParameters3D.new()
	q.from=at
	q.motion=delta
	q.margin=margin
	q.recovery_as_collision=recovery
	q.exclude_bodies=[query_actor]
	var r:=PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(query_rid,q,r):return []
	var normal:=r.get_collision_normal()
	var travel:=r.get_travel()
	return [r.get_collider()==(body if layer==1 else query_baked),
		[normal.x,normal.y,normal.z],[travel.x,travel.y,travel.z],r.get_collision_depth()]

func probe_pair(at:Transform3D,velocity:Vector3,margin:float) -> Dictionary:
	var shift:=velocity/float(Engine.physics_ticks_per_second)
	var goal:=at
	goal.origin+=shift
	return {
		"forward":[pair_sample(at,shift,margin,false,1),pair_sample(at,shift,margin,false,2)],
		"before_down":[pair_sample(at,-Vector3.UP*.006,margin,false,1),pair_sample(at,-Vector3.UP*.006,margin,false,2)],
		"goal_recover":[pair_sample(goal,Vector3.ZERO,margin,true,1),pair_sample(goal,Vector3.ZERO,margin,true,2)],
	}

func ride(dir: float, speed: float, lateral: float) -> Dictionary:
	var p := Vector3(7. if dir>0 else 29.,0.,lateral)+origin_offset
	var h := support(p)
	if h.is_empty() or h.collider != body:
		issues.append("wrong spawn owner")
		return {}
	var r := Rider.new()
	root.add_child(r)
	r.reset_at(h.position+Vector3.UP*.302)
	r.velocity=Vector3.ZERO
	if matched_query:
		check_query_actor(r)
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
	var witnesses: Array = []
	var matches: Array = []
	var observe := OS.get_environment("E03_RIDGE_WITNESS") == "1" and dir > 0. and lateral == 0. and speed < 3.
	for i in MAX_SAMPLES:
		var before := r.is_on_floor()
		var prior := r.get_floor_normal() if before else Vector3.ZERO
		var pose_before := r.global_transform
		var prior_velocity := r.velocity
		var paired: Dictionary={}
		if matched_query and before:
			paired=probe_pair(pose_before,prior_velocity,r.safe_margin)
		await step()
		if matched_query and before:
			matches.append({"tick":i,"fell":not r.is_on_floor(),"pairs":paired})
		var at := r.global_position
		var floor_h := support(at,[r.get_rid()])
		var exact_owner: bool = not floor_h.is_empty() and floor_h.collider == body
		if not exact_owner:
			owner_fail += 1
		if r.is_on_wall():
			side += 1
		if not r.is_on_floor():
			drops.append({"tick":i,"from_floor":before,"exact_owner":exact_owner,"pose":[at.x,at.y,at.z]})
		if observe and before and (not r.is_on_floor() or i % 16 == 0):
			var after := r.get_floor_normal() if r.is_on_floor() else Vector3.ZERO
			var tangent := prior_velocity.slide(prior) / float(Engine.physics_ticks_per_second)
			witnesses.append({"tick":i,"floor":r.is_on_floor(),
				"prior_normal":[prior.x,prior.y,prior.z],"after_normal":[after.x,after.y,after.z],
				"prior_velocity":[prior_velocity.x,prior_velocity.y,prior_velocity.z],
				"slide_contacts":r.get_slide_collision_count(),
				"down_from_output":observed_sweep(r, r.global_transform, -Vector3.UP*.006),
				"forward_from_input":observed_sweep(r, pose_before, tangent)})
		samples += 1
		if absf(at.x - p.x) >= 6.:
			break
	if matched_query:
		PhysicsServer3D.free_rid(query_rid)
	r.queue_free()
	await step()
	if owner_fail != 0 or side != 0:
		issues.append("support ownership or side collision invalid")
	if matched_query:
		print("E03_MATCHED_QUERY ",JSON.stringify({"profile":mode,"speed":speed,"rows":matches},"",true,true))
	if observe:
		print("E03_RIDGE_WITNESSES ", JSON.stringify({"profile":mode, "witnesses":witnesses}))
	return {"dir":dir,"initial_speed_m_s":speed,"offset":lateral,"ticks":samples,"owner_failures":owner_fail,"side_ticks":side,"drops":drops}

func check_query_actor(r:Rider) -> void:
	if r.collision_mask!=1:
		issues.append("stock actor would see alternate layer")
	var hits:=r.find_children("*","CollisionShape3D",true,false)
	assert(hits.size()>=1 and hits[0].shape is CapsuleShape3D)
	query_actor=r.get_rid()
	query_rid=PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(query_rid,PhysicsServer3D.BODY_MODE_KINEMATIC)
	PhysicsServer3D.body_set_collision_layer(query_rid,0)
	PhysicsServer3D.body_add_shape(query_rid,hits[0].shape.get_rid(),hits[0].transform)
	PhysicsServer3D.body_set_space(query_rid,r.get_world_3d().space)

func run() -> void:
	matched_query=OS.get_environment("E03_MATCHED_QUERY")=="1"
	bake_offset = OS.get_environment("E03_AB_BAKE_TRANSLATION") == "1"
	match OS.get_environment("E03_AB_TRANSLATION"):
		"", "unchanged":
			pass
		"negative_x":
			origin_offset=Vector3(-110.,0.,90.)
		"positive_x":
			origin_offset=Vector3(110.,0.,-90.)
		_:
			push_error("Invalid E03_AB_TRANSLATION")
			quit(2)
			return
	root3=Node3D.new()
	root.add_child(root3)
	var results: Dictionary = {}
	var profiles := ["flat_two","flat_grid","graded_grid"]
	if OS.get_environment("E03_SPLIT_GRADE_CROWN") == "1":
		profiles = ["flat_grid","grade_only_grid","crown_only_grid","graded_grid"]
	if OS.get_environment("E03_SPLIT_GRADE_CROWN") == "ridge":
		profiles = ["crossfall_left_grid","crossfall_right_grid","graded_grid"]
	if OS.get_environment("E03_SPLIT_GRADE_CROWN") == "ridge_order":
		profiles = ["graded_grid", "ridge_alt_diagonal", "ridge_reverse_order"]
	if OS.get_environment("E03_SPLIT_GRADE_CROWN") == "crown_blend":
		profiles = ["graded_grid","dense_crown_sharp","dense_crown_round_50mm","dense_crown_round_150mm"]
	if matched_query:
		if origin_offset!=Vector3(-110.,0.,90.) or bake_offset:
			push_error("matched query requires transformed negative-translation arm")
			quit(2)
			return
		profiles=["grade_only_grid","graded_grid"]
	for m in profiles:
		if not OS.get_environment("E03_AB_TRANSLATION").is_empty():
			print("E03_TRANSLATION_PHASE ",m," ",Time.get_ticks_msec())
		mode=m
		var triangles := make_support()
		for i in 3:
			await step()
		var rays := 0
		for x in [1.,6.,7.,12.,18.,24.,29.,31.,35.]:
			for z in [-2.,-1.505,0.,1.505,2.]:
				var hit := support(Vector3(x,height(x,z),z)+origin_offset)
				if hit.is_empty() or hit.collider != body or absf(hit.position.y-height(x,z))>.0001:
					issues.append("incorrect calibration ray")
				rays += 1
		var trials: Array = []
		if matched_query:
			for speed:float in [2.17,4.15]:
				trials.append(await ride(1.,speed,0.))
		else:
			for dir: float in [-1.,1.]:
				for speed: float in [2.17,4.15]:
					for lateral: float in [-1.505,0.,1.505]:
						trials.append(await ride(dir,speed,lateral))
		results[m]={"triangles":triangles,"preflight_rays":rays,"trials":trials}
		body.queue_free()
		if matched_query: query_baked.queue_free()
		for i in 3:
			await step()
	var report := {"engine":Engine.get_version_info().string,"fixed_hz":Engine.physics_ticks_per_second,"results":results,"issues":issues}
	if not OS.get_environment("E03_AB_TRANSLATION").is_empty():
		report["translation_xz"]=[origin_offset.x,origin_offset.z]
	if bake_offset:
		report["position_encoding"]="baked_vertices"
	print("E03_SYNTHETIC_SUPPORT_AB ",JSON.stringify(report))
	quit(0 if issues.is_empty() else 1)
