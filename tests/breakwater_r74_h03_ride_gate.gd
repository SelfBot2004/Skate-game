extends SceneTree
## Native H03 tests. QA spawns are not playable access.
## No geometry, floor flag, safety margin, support oracle or physics edits.
const Rider := preload("res://scripts/rider.gd")
const BOUNDS := Rect2(-226.,166.,64.,56.)
var scene: Node3D
var errors: Array[String] = []
var result_rows: Array[Dictionary] = []
var hold_rows: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func frame() -> void:
	await physics_frame
	await process_frame

func v2(x: Array) -> Vector2:
	return Vector2(float(x[0]),float(x[1]))

func v3(x: Array) -> Vector3:
	return Vector3(float(x[0]),float(x[1]),float(x[2]))

func xz(q: Vector3) -> Vector2:
	return Vector2(q.x,q.z)

func ray(from: Vector3,to: Vector3,excluding: Array[RID] = []) -> Dictionary:
	return scene.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from,to,1,excluding))

func down(p: Vector3, high: float, low: float, excluding: Array[RID] = []) -> Dictionary:
	return ray(p+Vector3.UP*high,p+Vector3.UP*low,excluding)

func label(body: Node) -> String:
	if body.name == "Collision":
		return String(body.get_parent().name)+"/Collision"
	return String(body.name)

func any_name(s: String, parts: Array) -> bool:
	for exact_prefix: String in parts:
		if s.begins_with(exact_prefix):
			return true
	return false

func run() -> void:
	var input := OS.get_cmdline_user_args()
	if input.size()!=1:
		printerr("Usage: -- res://tests/data/h03_ride_cases.json")
		quit(2)
		return
	var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(input[0]))
	if not cfg is Dictionary or not cfg.get("trials",null) is Array or not cfg.get("holds",null) is Array:
		printerr("Invalid H03 ride suite")
		quit(2)
		return
	var packed := load(String(cfg.scene)) as PackedScene
	if packed==null:
		printerr("No loaded bowl fixture")
		quit(2)
		return
	scene=packed.instantiate() as Node3D
	root.add_child(scene)
	for i in 3: await frame()
	for h: Dictionary in cfg.holds:
		var start := v3(h.from)
		var goal := v3(h.to)
		var hit := ray(start,goal)
		var actual := label(hit.collider) if not hit.is_empty() else ""
		var good := any_name(actual,h.bodies)
		hold_rows.append({"name":h.name,"from":h.from,"to":h.to,"actual":actual,"pass":good})
		if not good: errors.append(String(h.name)+": failed guarded barrier probe")
	for t: Dictionary in cfg.trials:
		var result := await trial(t)
		result_rows.append(result)
		if not result.pass: errors.append(String(t.name)+": "+str(result.errors))
	print("H03_NATIVE_RIDE ",JSON.stringify({"scene":cfg.scene,"errors":errors,"holds":hold_rows,
			"results":result_rows,"without_roll_assist":true}))
	quit(0 if errors.is_empty() else 1)

func trial(cfg: Dictionary) -> Dictionary:
	var start := v2(cfg.start)
	var dest := v2(cfg.goal)
	var h := (dest-start).normalized()
	var tangent := Vector3(h.x,0,h.y)
	var mode: String = cfg.get("mode","traverse_stop")
	var err: Array[String] = []
	var spawn := down(Vector3(start.x,0,start.y),3,-9)
	if spawn.is_empty() or not any_name(label(spawn.collider),cfg.floor) or spawn.normal.y<.60:
		return {"name":cfg.name,"mode":mode,"pass":false,"errors":["invalid actual supported spawn"],"actual_floor":label(spawn.collider) if not spawn.is_empty() else null}
	var rider := Rider.new()
	root.add_child(rider)
	rider.reset_at(spawn.position+Vector3.UP*.302)
	rider.velocity=Vector3.ZERO
	for i in 24: await frame()
	if not rider.is_on_floor(): err.append("spawn could not settle")
	rider.heading=tangent
	rider.velocity=tangent.slide(spawn.normal).normalized()*float(cfg.speed_mps)
	var actual_start := xz(rider.global_position)
	var wheels: Array[MeshInstance3D] = []
	var mesh_vertices: Array[PackedVector3Array] = []
	for s in ["FL","FR","RL","RR"]:
		var node := rider.find_child("skateboard_wheel_"+s+"_mesh",true,false) as MeshInstance3D
		if node==null or node.mesh==null: continue
		wheels.append(node)
		var vertices := PackedVector3Array()
		for surf in node.mesh.get_surface_count():
			vertices.append_array(node.mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX])
		mesh_vertices.append(vertices)
	if wheels.size()!=4: err.append("not four rendered wheel meshes")
	var support_set: Dictionary = {}
	var off_support: Dictionary = {}
	var seen_walls: Dictionary = {}
	var deepest := INF
	var highest := -INF
	var peak := 0.0
	var progress := 0.0
	var farthest := 0.0
	var cross := 0.0
	var sampled := 0
	var missed_wheels := 0
	var levitation := 0
	var worst_nearest_tire := -INF
	var losses := 0
	var longest_loss := 0
	var chain := 0
	var loss_trace: Array[Dictionary] = []
	var outside := false
	var did_stop := false
	var brake := false
	var rolled_back := false
	var last_pos := rider.global_position
	var default_end := actual_start.distance_to(dest)
	var brake_at := float(cfg.get("brake_at",default_end))
	var stop_longest := float(cfg.get("stop_before",brake_at+4.0))
	for tick in int(cfg.get("ticks",1250)):
		# Only player-like native controls after the starting injection.
		rider.steer=0.0
		if bool(cfg.get("line_steer",false)) and not brake:
			var target := actual_start+h*(progress+1.9)
			var correction := target-xz(rider.global_position)
			var heading_target := Vector3(correction.x,0,correction.y).normalized()
			rider.steer=clampf(rider.heading.signed_angle_to(heading_target,Vector3.UP)*1.9,-.72,.72)
		var pacing := float(cfg.get("pace_mps",0))
		rider.throttle=-1.0 if brake else (.13 if pacing>0 and rider.velocity.length()<pacing-.02 else 0.)
		await frame()
		last_pos=rider.global_position
		if not last_pos.is_finite():
			err.append("nonfinite actual rider position")
			break
		var p := xz(last_pos)
		var delta := p-actual_start
		progress=delta.dot(h)
		farthest=maxf(farthest,progress)
		cross=maxf(cross,absf(h.cross(delta)))
		deepest=minf(deepest,last_pos.y)
		highest=maxf(highest,last_pos.y)
		peak=maxf(peak,rider.velocity.length())
		if not BOUNDS.grow(-.18).has_point(p):
			outside = true
			break
		var ground := down(last_pos,1.0,-2.4,[rider.get_rid()])
		var floor_ok := rider.is_on_floor()
		if not ground.is_empty():
			var support := label(ground.collider)
			support_set[support]=int(support_set.get(support,0))+1
			if not any_name(support,cfg.floor): off_support[support]=true
		else:
			off_support["missing terrain ray"]=true
		if not floor_ok:
			losses+=1
			chain+=1
			longest_loss=maxi(longest_loss,chain)
			if loss_trace.size()<36:
				loss_trace.append({"tick":tick,"s_m":progress,"x":p.x,"z":p.y,"y":last_pos.y,
					"floor_probe":label(ground.collider) if not ground.is_empty() else "missing",
					"capsule_sweep":sweep(rider)})
		else:
			chain=0
		if tick%4==0 and wheels.size()==4:
			var best := INF
			var available := 0
			for j in wheels.size():
				var w := wheels[j]
				var hit := down(w.global_position,.25,-.45,[rider.get_rid()])
				if hit.is_empty():
					missed_wheels+=1
					continue
				available+=1
				var plane_point := w.to_local(hit.position)
				var normal: Vector3 = w.global_basis.transposed()*hit.normal
				for v: Vector3 in mesh_vertices[j]:
					best=minf(best,1000.*normal.dot(v-plane_point))
			if available==4:
				sampled+=1
				levitation+=int(best>5.0)
				worst_nearest_tire=maxf(worst_nearest_tire,best)
		for c_idx in rider.get_slide_collision_count():
			var hit := rider.get_slide_collision(c_idx)
			if hit.get_normal().y<.50:
				var body := label(hit.get_collider())
				seen_walls[body]=true
		if mode=="expected_rollback" and farthest>=float(cfg.get("min_run_m",1.0)):
			rolled_back=rolled_back or (rider.velocity.dot(tangent)<-.25 and farthest-progress>.45)
			if rolled_back and farthest-progress>=float(cfg.get("return_m",1.0)):
				brake=true
		elif mode=="held_guard":
			if not seen_walls.is_empty():
				brake=true
		elif progress>=brake_at:
			brake=true
		if brake and rider.velocity.length()<.10 and floor_ok:
			did_stop=true
			break
		if not mode=="expected_rollback" and progress>stop_longest+.15:
			break
	rider.queue_free()
	await frame()
	if outside: err.append("actual rider left guarded bowl bounds")
	if losses: err.append("unexpected continuous native floor loss")
	if not off_support.is_empty(): err.append("support escaped specified native bowl geometry")
	if missed_wheels or levitation or sampled<8: err.append("actual wheel support gate failed")
	if not did_stop: err.append("not safely stopped")
	if cross>float(cfg.get("max_cross_m",1.0)): err.append("crossed lateral hold")
	if progress>stop_longest: err.append("crossed required stop margin")
	if peak>float(cfg.get("peak_cap_mps",19.0)): err.append("out-of-scope speed")
	if mode=="expected_rollback":
		if not rolled_back: err.append("native uphill rollback not reproduced")
		if not seen_walls.is_empty(): err.append("rollback relied on obstruction")
	elif mode=="held_guard":
		if seen_walls.is_empty(): err.append("no actual guard contact")
		for n in seen_walls:
			if not any_name(n,cfg.get("guard",[])): err.append("unexpected guard "+n)
	else:
		if farthest<float(cfg.get("min_run_m",brake_at-.05)): err.append("failed to reach the exit/roll target")
		if not seen_walls.is_empty(): err.append("unexpected side impact")
	if cfg.has("lowest_rider_y") and deepest>float(cfg.lowest_rider_y): err.append("deep bowl floor group not reached")
	if cfg.has("min_finish_y") and last_pos.y<float(cfg.min_finish_y): err.append("rollout shelf grade not attained")
	return {"name":cfg.name,"mode":mode,"pass":err.is_empty(),"errors":err,
		"deepest_rider_y":deepest,"highest_rider_y":highest,"peak_mps":peak,"farthest_m":farthest,
		"drift_m":cross,"end_s_m":progress,"stopped":did_stop,"rolled_back":rolled_back,
		"end_xyz":[last_pos.x,last_pos.y,last_pos.z],"floor_bodies":support_set,"side_contacts":seen_walls.keys(),
		"off_support":off_support.keys(),"floor_losses":losses,"longest_loss":longest_loss,
		"loss_trace":loss_trace,"rendered_support_samples":sampled,"missed_wheel_rays":missed_wheels,
		"all_tires_over_5mm":levitation,"worst_nearest_tire_mm":worst_nearest_tire if is_finite(worst_nearest_tire) else null}

func sweep(r: SkateRider) -> Dictionary:
	var query := PhysicsTestMotionParameters3D.new()
	query.from=r.global_transform
	query.margin=r.safe_margin
	for distance_mm: float in [3.,6.,12.,25.]:
		query.motion=Vector3.DOWN*distance_mm*.001
		var result := PhysicsTestMotionResult3D.new()
		if PhysicsServer3D.body_test_motion(r.get_rid(),query,result):
			return {"distance_mm":distance_mm,"travel_mm":1000.*result.get_travel().length(),
				"surface":label(result.get_collider()),"normal_y":result.get_collision_normal().y}
	return {"distance_mm":25,"found":false}
