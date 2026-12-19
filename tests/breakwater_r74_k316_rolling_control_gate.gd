extends SceneTree
const Rider := preload("res://scripts/rider.gd")
const North := preload("res://examples/breakwater_r74/BreakwaterR74K316NorthQAPreview.tscn")
const Old := preload("res://examples/breakwater_r74/BreakwaterR74K316QAPreview.tscn")
const Group := &"k316_north_rolling_contact_qa"
var issues: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func frame() -> void:
	await physics_frame
	await process_frame

func run() -> void:
	var old := Old.instantiate()
	root.add_child(old)
	await frame()
	if get_nodes_in_group(Group).size() != 0:
		issues.append("original path unexpectedly opted in")
	old.queue_free()
	await frame()
	var stage := North.instantiate() as Node3D
	root.add_child(stage)
	await frame()
	var surface := stage.get_node("StageK316/K316Path/Collision") as StaticBody3D
	if get_nodes_in_group(Group) != [surface]:
		issues.append("opt-in escaped the exact paved collider")
	var trials: Array[Dictionary] = []
	for z: float in [179.0, 194.0]:
		for x: float in [-230.65, -229.35]:
			for direction: float in [-1.0, 1.0]:
				var origin := Vector3(x, 3.0, z)
				var still_surface := stage.get_world_3d().direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*5.0))
				if still_surface.is_empty() or still_surface.collider != surface:
					issues.append("control missed exact surface")
					continue
				var position := Vector3(x,still_surface.position.y+.302,z)
				var a := await ollie(position,direction,surface,false)
				var b := await ollie(position,direction,surface,true)
				var passed: bool = a.trace == b.trace and b.air_frames > 35 and b.apex > .7 and b.landed
				if not passed:
					issues.append("actual path ollie not equivalent at %s %s" % [position,direction])
				trials.append({"x":x,"z":z,"dir":direction,"air_frames":b.air_frames,
					"apex_m":b.apex,"same":a.trace == b.trace,"passed":passed})
	print("K316_CONTACT_NEGATIVE_CONTROLS ",
		JSON.stringify({"issues":issues,"ollies":trials}))
	quit(0 if issues.is_empty() else 1)

func ollie(p: Vector3,direction: float,surface: StaticBody3D,enabled: bool) -> Dictionary:
	var r := Rider.new()
	root.add_child(r)
	if enabled:
		r.rolling_contact_surface = surface
	r.reset_at(p)
	r.velocity = Vector3.ZERO
	for i in 24:
		await frame()
	if not r.is_on_floor():
		issues.append("ollie support did not settle")
	r.heading = Vector3(0,0,direction)
	r.velocity = r.heading * 2.6
	var y0 := r.position.y
	var trace: Array = []
	var apex := 0.0
	var air_frames := 0
	var landed := false
	r.jump_requested = true
	for f in 90:
		await frame()
		trace.append([r.position,r.velocity,r.is_on_floor(),r.is_on_wall()])
		if not r.is_on_floor():
			air_frames += 1
		apex = maxf(apex,r.position.y-y0)
		if air_frames > 10 and r.is_on_floor():
			landed = true
			break
	r.queue_free()
	await frame()
	return {"trace":trace,"air_frames":air_frames,"apex":apex,"landed":landed}
