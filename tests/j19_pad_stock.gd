extends SceneTree
## Unchanged native SkateRider approaching each J19 closure from inside.
## Track floor flags independently of successful physical stop.
const Rider := preload("res://scripts/rider.gd")
var issues: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func point(at: Vector2, y: float) -> Vector3:
	return Vector3(at.x, y, at.y)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass opt-in J19 scene")
		quit(2)
		return
	var scene := (load(args[0]) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 6:
		await physics_frame
		await process_frame
	var kit := scene.get_node_or_null("J19PadHolds")
	if kit == null or not kit.closed_ready:
		printerr("Missing exact physical J19 guard kit")
		quit(2)
		return
	var space := root.world_3d.direct_space_state
	var cases: Array[Dictionary] = []
	var guards := 0
	var strict := 0
	var flags := 0
	for id: String in kit.installed:
		var spec: Dictionary = kit.installed[id]
		for lateral: float in [-1.1, 0., 1.1]:
			var at: Vector2 = spec.xz + spec.inward * 4.8 + spec.axis * lateral
			var surface := space.intersect_ray(PhysicsRayQueryParameters3D.create(point(at, 7.), point(at, -2.), 1))
			if surface.is_empty() or not owns(surface.collider):
				issues.append("%s missing native J19 stock start at %s" % [id, lateral])
				continue
			var r := Rider.new()
			root.add_child(r)
			r.reset_at(surface.position + Vector3.UP * .302)
			r.velocity = Vector3.ZERO
			for i in 24:
				await physics_frame
				await process_frame
			var stable_spawn := r.is_on_floor()
			var heading: Vector3 = point(-spec.inward, 0.)
			r.heading = heading
			r.velocity = heading.slide(surface.normal).normalized() * 2.24
			var guard := false
			var halted := false
			var breach := false
			var support_bad := 0
			var wheel_misses := 0
			var wheels: Array[MeshInstance3D] = []
			for tag: String in ["FL", "FR", "RL", "RR"]:
				var wheel := r.find_child("skateboard_wheel_" + tag + "_mesh", true, false) as MeshInstance3D
				if wheel != null: wheels.append(wheel)
			var floor_frames: Array[Array] = []
			var side_hits := {}
			for i in 360:
				r.throttle = -1. if guard else (.13 if r.velocity.length() < 2.215 else 0.)
				var aim: Vector3 = point(spec.xz + spec.axis * lateral, r.global_position.y) - r.global_position
				r.steer = clampf(r.heading.signed_angle_to(aim.normalized(), Vector3.UP) * 2.25, -.8, .8) if aim.length() > .4 else 0.
				await physics_frame
				await process_frame
				var at_now := Vector2(r.global_position.x, r.global_position.z)
				if (at_now - spec.terminal_xz).dot(spec.inward) < -.18:
					breach = true
					break
				var under := drop(space, r.global_position, r.get_rid())
				support_bad += int(under.is_empty() or not owns(under.collider))
				if not r.is_on_floor():
					floor_frames.append([i, r.global_position.x, r.global_position.y, r.global_position.z, owner_label(under.collider) if not under.is_empty() else "missing"])
				if i % 4 == 0:
					for wheel in wheels:
						var h := drop(space, wheel.global_position, r.get_rid(), .26, -.46)
						wheel_misses += int(h.is_empty() or not owns(h.collider))
				for j in r.get_slide_collision_count():
					var col := r.get_slide_collision(j)
					if col.get_normal().y >= .70: continue
					var other := col.get_collider() as Node
					if other == spec.body:
						guard = true
					elif other != null:
						side_hits[owner_label(other)] = true
				if guard and r.velocity.length() < .1 and r.is_on_floor():
					halted = true
					break
			var margin: float = (Vector2(r.global_position.x, r.global_position.z) - spec.terminal_xz).dot(spec.inward)
			r.queue_free()
			await process_frame
			var stop := guard and halted and not breach and margin >= .20
			var ok := stop and stable_spawn and support_bad == 0 and floor_frames.is_empty() and side_hits.is_empty() and wheels.size() == 4 and wheel_misses == 0
			guards += int(stop)
			strict += int(ok)
			flags += floor_frames.size()
			if not ok: issues.append("%s %.2f not strict" % [id, lateral])
			cases.append({"id": id,"lateral_m": lateral,"native_stop": stop,"strict": ok,"margin_m": margin,"actual_wheels": wheels.size(),"wheel_misses": wheel_misses,"non_j19_support_frames": support_bad,"unrelated_sides":side_hits.keys(),"floor_flags":floor_frames})
	print("J19_PAD_STOCK ", JSON.stringify({"native_stock_controller": true, "total": cases.size(), "exact_stops": guards, "strict_pass": strict, "floor_flags": flags, "issues": issues, "cases": cases}))
	quit(int(not issues.is_empty() or cases.size() != 9))

func owner_label(body: Node) -> String:
	return String(body.get_parent().name) if body.name == "Collision" and body.get_parent() != null else String(body.name)

func owns(body: Node) -> bool:
	return owner_label(body).begins_with("J19") and not body.is_in_group("j19_pad_terminal_guard")

func drop(space: PhysicsDirectSpaceState3D, p: Vector3, exclude: RID, up := .30, down := -1.6) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.UP * down, 1, [exclude]))
