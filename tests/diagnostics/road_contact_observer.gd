extends Node
## Read-only bracket around the stock rider's normal priority-0 physics callback.
## Never assigns player velocity, contact state, snap, input or world transforms.
var before := true
var book: Dictionary

func _physics_process(delta: float) -> void:
	var occupant: Variant = book.get("rider")
	if not is_instance_valid(occupant):
		return
	var rider := occupant as SkateRider
	if rider == null:
		return
	if before:
		book.elapsed = int(book.get("elapsed", 0)) + 1
		book.pre = _record(rider)
		book.pre_transform = rider.global_transform
		return
	var elapsed: int = book.elapsed
	var warmup: int = book.warmup
	if elapsed <= warmup:
		return
	var row := _record(rider)
	var prior: Dictionary = book.pre
	var lose: bool = not bool(row.floor)
	var recover: bool = bool(row.floor) and not bool(prior.floor)
	if not lose and not recover and (elapsed - warmup - 1) % 8 != 0:
		return
	var collisions: Array[Dictionary] = []
	for i in rider.get_slide_collision_count():
		var impact := rider.get_slide_collision(i)
		collisions.append({"body": _name(impact.get_collider()), "normal": _vec(impact.get_normal())})
	var wheel_probes: Array[String] = []
	for tag: String in ["FL", "FR", "RL", "RR"]:
		var wheel := rider.find_child("skateboard_wheel_" + tag + "_mesh", true, false) as MeshInstance3D
		var w := _ray(rider, wheel.global_position, .26, -.46) if wheel != null else {}
		wheel_probes.append(w.get("owner", "missing"))
	var entry := {"tick": elapsed - warmup - 1, "physics_frame": Engine.get_physics_frames(), "dt": delta,
		"classification": ("floor_loss" if bool(prior.floor) else "already_air") if lose else ("recovery" if recover else "periodic_control"),
		"pre": prior, "post": row, "incoming_reconstructed": _vec(_incoming(rider,prior,delta)),
		"slide_collisions": collisions, "wheel_support": wheel_probes,
		"post_floor_ray": _ray(rider,rider.global_position,1.,-1.6),
		"pre_capsule": _query(rider,book.pre_transform), "post_capsule": _query(rider,rider.global_transform)}
	book.rows.append(entry)

func _record(r: SkateRider) -> Dictionary:
	return {"floor": r.is_on_floor(),"wall":r.is_on_wall(),"ceiling":r.is_on_ceiling(),
		"normal":_vec(r.get_floor_normal()) if r.is_on_floor() else null, "position":_vec(r.global_position),
		"velocity":_vec(r.velocity),"real_velocity":_vec(r.get_real_velocity()),
		"snap_m":r.floor_snap_length,"safe_margin_m":r.safe_margin,"throttle":r.throttle,
		"jump_requested":r.jump_requested,"grace_s":r.spawn_grace,
		"rolling_opt_in":is_instance_valid(r.rolling_contact_surface)}

func _incoming(r: SkateRider, prior: Dictionary, dt: float) -> Vector3:
	# Reconstruct only from pre-state / post-steer heading. Grounded tangent,
	# projection, drag, braking and optional pop are stock rider.gd terms.
	# This is not an engine-internal move_and_slide proof.
	var p: Array = prior.velocity
	var v := Vector3(p[0],p[1],p[2])
	if bool(prior.floor) and float(prior.grace_s) <= dt:
		var raw: Array = prior.normal
		var n := Vector3(raw[0],raw[1],raw[2])
		var tangent := r.heading.slide(n).normalized()
		var throttle: float = prior.throttle
		v = v.slide(n)
		v += (Vector3.DOWN*SkateRider.G).slide(n)*dt
		v += tangent*maxf(0.,throttle)*SkateRider.PUSH_ACCEL*dt
		v = v.lerp(tangent*v.dot(tangent),clampf(5.*dt,0.,1.))
		v = v.move_toward(Vector3.ZERO,SkateRider.ROLL_DRAG*dt)
		if throttle < 0.: v = v.move_toward(Vector3.ZERO,9.*-throttle*dt)
		if bool(prior.jump_requested): v += n*4.8
	else:
		v += Vector3.DOWN*SkateRider.G*dt
	return v.limit_length(SkateRider.MAX_SPEED)

func _query(r: SkateRider, at: Transform3D) -> Array[Dictionary]:
	var snapshots: Array[Dictionary] = []
	for d: float in [.003, .006]:
		var q := PhysicsTestMotionParameters3D.new()
		q.from = at
		q.motion = -r.up_direction*d
		q.margin = r.safe_margin
		var hit := PhysicsTestMotionResult3D.new()
		if PhysicsServer3D.body_test_motion(r.get_rid(),q,hit):
			snapshots.append({"depth_mm":1000.*d,"travel_mm":1000.*hit.get_travel().length(),
				"owner":_name(hit.get_collider()),"normal":_vec(hit.get_collision_normal())})
		else:
			snapshots.append({"depth_mm":1000.*d,"missing":true})
	return snapshots

func _ray(r: SkateRider,p: Vector3,up: float,down: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*up,p+Vector3.UP*down,1,[r.get_rid()])
	var h := r.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty(): return {}
	return {"owner":_name(h.collider),"vertical_distance_mm":1000.*(p.y-h.position.y),"normal":_vec(h.normal)}

func _name(owner: Object) -> String:
	if not owner is Node: return "missing"
	var n := owner as Node
	return String(n.get_parent().name) if n.name == "Collision" and n.get_parent() != null else String(n.name)

func _vec(v: Vector3) -> Array:
	return [v.x,v.y,v.z]
