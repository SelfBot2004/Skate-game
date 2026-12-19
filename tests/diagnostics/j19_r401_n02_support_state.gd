extends "res://tests/breakwater_r74_road_batch_stock.gd"
## One closed fixture load. Retains independent stock ride outcomes from road
## gate and observes selected strict passing controls and affected approaches.
const Observer := preload("res://tests/diagnostics/road_contact_observer.gd")
const FIXTURE := "res://examples/breakwater_r74/j19_shared/BreakwaterJ19ClosedGradeQA.tscn"
var shared := {"warmup":24,"rider":null,"elapsed":0,"rows":[]}
var samples: Array[Dictionary] = []

func attach_rider(n: Node) -> void:
	if n is SkateRider:
		shared.rider = n
		shared.elapsed = 0
		shared.rows = []

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if not args.is_empty() else FIXTURE
	var p := load(path) as PackedScene
	if p == null:
		quit(2)
		return
	scene = p.instantiate() as Node3D
	root.add_child(scene)
	for i in 6: await step()
	terrain = scene.get_node("R74Terrain")
	var jkit := scene.get_node_or_null("J19PadHolds")
	var roads := scene.get_node_or_null("RoadBatchHolds")
	if jkit == null or roads == null or not jkit.closed_ready or not roads.closed_ready:
		push_error("Exact inherited caps required")
		quit(2)
		return
	for priority: int in [-100,100]:
		var observer := Observer.new()
		observer.process_physics_priority = priority
		observer.before = priority < 0
		observer.book = shared
		root.add_child(observer)
	root.child_entered_tree.connect(attach_rider)
	for name: String in ["J19NorthPadHold", "J19SouthPadHold", "J19EastPadHold"]:
		for offset: float in ([0.,1.1] if name != "J19EastPadHold" else [0.]):
			var got := await j19_trial(jkit.installed[name],offset)
			samples.append({"name":name + " offset " + str(offset),"stock":got,"observed":shared.rows})
	guard_group = "road_batch_terminal_guard"
	var all_rows: Array = terrain.road_rows
	for id: String in ["R401SouthDual","NorthN02S01975"]:
		var candidates := all_rows.filter(func(row: Dictionary) -> bool: return row.id == id)
		if candidates.size() != 1:
			push_error("Missing staged road " + id)
			quit(2)
			return
		var row: Dictionary = candidates[0]
		span_id = id
		west_s = row.start_m
		east_s = row.end_m
		half_width = row.width_m*.5
		paving = terrain.get_node_or_null(span_id+"Carriageway/Collision") as StaticBody3D
		if paving == null:
			quit(2)
			return
		route_xz.clear()
		stations.clear()
		var count := ceili((east_s-west_s)*2.)
		for i in count+1:
			var s := lerpf(west_s,east_s,float(i)/count)
			stations.append(s)
			route_xz.append(xz(center(s)))
		for config: Array in ([["coast",1.,3.32],["held",1.,2.24],["held",-1.,2.24]] if id == "R401SouthDual" else [["held",-1.,2.24],["held",1.,2.24],["coast",-1.,3.32]]):
			var result := await ride(config[1],config[2],0.,config[0])
			samples.append({"name":id + " " + str(result.name),"stock":result,"observed":shared.rows})
	print("ROAD_SUPPORT_STATE ", JSON.stringify({"stock_source_untouched":true,"sparse_control_probe_every_n":8,"checks":samples}))
	quit(0)

func j19_trial(spec: Dictionary,u: float) -> Dictionary:
	var space := root.world_3d.direct_space_state
	var at_start: Vector2 = spec.xz + spec.inward*4.8 + spec.axis*u
	var root_floor := ground(v3(at_start,0.),7.,-2.)
	if root_floor.is_empty():
		return {"invalid":true}
	var r := Rider.new()
	root.add_child(r)
	r.reset_at(root_floor.position+Vector3.UP*.302)
	r.velocity = Vector3.ZERO
	for i in 24: await step()
	var spawn_ok := r.is_on_floor()
	var axis: Vector3 = v3(-spec.inward,0.)
	r.heading = axis
	r.velocity = axis.slide(root_floor.normal).normalized()*2.24
	var guard := false
	var guard_tick := -1
	var floor_loss := 0
	var wheel_misses := 0
	var wrong_support := 0
	var done := false
	var out := false
	var wheels: Array[MeshInstance3D] = []
	for tag: String in ["FL","FR","RL","RR"]:
		var obj := r.find_child("skateboard_wheel_"+tag+"_mesh",true,false) as MeshInstance3D
		if obj != null: wheels.append(obj)
	for i in 360:
		r.throttle = -1. if guard else (.13 if r.velocity.length()<2.215 else 0.)
		var aim: Vector3 = v3(spec.xz+spec.axis*u,r.global_position.y)-r.global_position
		r.steer = clampf(r.heading.signed_angle_to(aim.normalized(),Vector3.UP)*2.25,-.8,.8) if aim.length()>.4 else 0.
		await step()
		var local: float = (xz(r.global_position)-spec.terminal_xz).dot(spec.inward)
		if local < -.18:
			out = true
			break
		floor_loss += int(not r.is_on_floor())
		var h := ground(r.global_position,.30,-1.6,[r.get_rid()])
		wrong_support += int(h.is_empty() or not body_label(h.collider).begins_with("J19Pad"))
		if i%4==0:
			for w: MeshInstance3D in wheels:
				var contact := ground(w.global_position,.26,-.46,[r.get_rid()])
				wheel_misses += int(contact.is_empty() or not body_label(contact.collider).begins_with("J19Pad"))
		for j in r.get_slide_collision_count():
			var col := r.get_slide_collision(j)
			if col.get_normal().y<.70 and col.get_collider()==spec.body:
				guard = true
				if guard_tick < 0: guard_tick = i
		if guard and r.velocity.length()<.1 and r.is_on_floor():
			done = true
			break
	var margin: float = (xz(r.global_position)-spec.terminal_xz).dot(spec.inward)
	r.queue_free()
	await process_frame
	var stopped := done and guard and not out and margin>=.20
	return {"did_stop":stopped,"guard_tick":guard_tick,"margin_m":margin,"floor_losses":floor_loss,
		"wrong_support":wrong_support,"wheel_ray_misses":wheel_misses,"actual_wheels":wheels.size(),
		"pass":stopped and spawn_ok and floor_loss==0 and wrong_support==0 and wheel_misses==0 and wheels.size()==4}

func v3(p: Vector2,y: float) -> Vector3:
	return Vector3(p.x,y,p.y)
