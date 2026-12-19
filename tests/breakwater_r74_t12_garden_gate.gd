extends SceneTree
const QA := preload("res://examples/breakwater_r74/BreakwaterR74GardenBermQA.tscn")
const Rider := preload("res://scripts/rider.gd")
var errors: Array[String] = []
var probe_count := 0
var terrain: Node3D
var space: PhysicsDirectSpaceState3D

func _initialize() -> void:
	call_deferred("_run")

func _frame() -> void:
	await physics_frame
	await process_frame

func _height(x: float,z: float, mask: int = 1, exclude: Array[RID] = []) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,5,z),Vector3(x,-2,z),mask,exclude))

func _run() -> void:
	var scene := QA.instantiate()
	root.add_child(scene)
	terrain = scene.get_node("R74Terrain")
	var berm := terrain.get_node_or_null("GardenBermCollision") as StaticBody3D
	if berm == null:
		push_error("Closed T12 scene did not install its grade")
		quit(1)
		return
	for i in 3: await _frame()
	space = root.world_3d.direct_space_state
	berm.collision_layer = 2
	await _frame()
	var shape_worst := 0.0
	var shape_worst_at := Vector2.ZERO
	var seam_worst := 0.0
	var r: Rect2 = terrain.REGISTER_BOUNDS
	if terrain._matches_register({}) or terrain._sampling_grid_ready({}):
		errors.append("Invalid register or sampled data erroneously authorizes the terrain cut")
	for i in 35:
		for j in 91:
			var p := r.position - Vector2(.065,.065) + Vector2((i+.317)/35.,(j+.447)/91.)*(r.size+Vector2(.13,.13))
			var a := _height(p.x,p.y,1)
			var b := _height(p.x,p.y,2)
			probe_count += 1
			if a.is_empty() == b.is_empty() and errors.size()<40:
				errors.append("missing or duplicate terrain %s" % p)
			if not b.is_empty():
				var expected: float = terrain.design_y(p)
				if absf(float(b.position.y)-expected) > shape_worst:
					shape_worst = absf(float(b.position.y)-expected)
					shape_worst_at = p
	for k in range(2):
		for i in 58:
			var f := (i+.47)/58.
			for side in [false,true]:
				var p: Vector2
				var inward: Vector2
				if k == 0:
					p = Vector2(r.end.x if side else r.position.x,lerpf(r.position.y,r.end.y,f))
					inward = Vector2.LEFT if side else Vector2.RIGHT
				else:
					p = Vector2(lerpf(r.position.x,r.end.x,f),r.end.y if side else r.position.y)
					inward = Vector2.UP if side else Vector2.DOWN
				var a := _height(p.x-inward.x*.005,p.y-inward.y*.005,1)
				var b := _height(p.x+inward.x*.005,p.y+inward.y*.005,2)
				probe_count += 1
				if a.is_empty() or b.is_empty():
					errors.append("missed seam %s"%p)
				else:
					seam_worst = maxf(seam_worst, absf(a.position.y-b.position.y))
	if shape_worst > .0035 or seam_worst > .002:
		errors.append("shape or terrain join tolerance exceeded")
	var top := _height(r.get_center().x,r.get_center().y,2)
	if top.is_empty() or absf(top.position.y - float(terrain.macro_y(r.get_center()))-.45) > .0005:
		errors.append("Missing exact 0.45 m crest")
	if OS.get_cmdline_user_args().has("--geometry-only"):
		print("T12_GEOMETRY ",JSON.stringify({"geometry_probes":probe_count,"shape_error_m":shape_worst,"seam_error_m":seam_worst,"errors":errors}))
		quit(0 if errors.is_empty() else 1)
		return
	berm.collision_layer = 1
	await _frame()
	var rides: Array = []
	for direction: int in [-1,1]:
		for target: float in [3.2,3.8,4.4]:
			for lateral: float in [-.38,0.0,.38]:
				var record := await _ride(r,direction,target,lateral)
				rides.append(record)
				if not record.ok:
					errors.append("Held ride %s" % [record])
	print("T12_CLOSED ",JSON.stringify({"geometry_probes":probe_count,"shape_error_m":shape_worst,"shape_worst_at":str(shape_worst_at),"seam_error_m":seam_worst,"errors":errors,"rides":rides}))
	quit(0 if errors.is_empty() else 1)

func _ride(r: Rect2,direction: int,speed: float,lateral: float) -> Dictionary:
	var start_z := r.position.y-.35 if direction > 0 else r.end.y+.35
	var stop_z := r.end.y-.8 if direction > 0 else r.position.y+.8
	var end_z := r.end.y+.8 if direction > 0 else r.position.y-.8
	var x := r.get_center().x + lateral
	var hit := _height(x,start_z)
	if hit.is_empty():
		return {"ok":false,"reason":"unsupported spawn"}
	var rider := Rider.new()
	root.add_child(rider)
	rider.reset_at(hit.position+Vector3.UP*.302)
	# Game reset includes a launch speed. Discard it in fixture setup so both
	# directions start at their intended coordinates with no head start.
	rider.velocity = Vector3.ZERO
	for i in 20: await _frame()
	var direction3 := Vector3(0,0,direction)
	rider.heading = direction3
	rider.velocity = direction3 * speed
	var ground_flags := 0
	var lost_rays := 0
	var wall_flags := 0
	var hit_crest := false
	var stopped := false
	var escaped := false
	for i in 480:
		await _frame()
		var z := rider.position.z
		hit_crest = hit_crest or (z-r.get_center().y)*direction>0.0
		ground_flags += int(not rider.is_on_floor())
		wall_flags += int(rider.is_on_wall() or rider.is_on_ceiling())
		lost_rays += int(_height(rider.position.x,z,1,[rider.get_rid()]).is_empty())
		if (z-stop_z)*direction > 0:
			rider.throttle = -1.0
			if rider.velocity.length()<.10 and rider.is_on_floor():
				stopped=true
				break
		if (z-end_z)*direction > 0 or absf(rider.position.x-x) > .30:
			escaped=true
			break
	var last := rider.position.z
	rider.queue_free()
	await _frame()
	return {"ok":hit_crest and stopped and not escaped and not ground_flags and not lost_rays and not wall_flags,
		"crest":hit_crest,"stop":stopped,"z_end":last,"speed":speed,"lateral":lateral,"direction":direction,
		"escaped":escaped,"ground_flags":ground_flags,"walls":wall_flags,"lost_rays":lost_rays}
