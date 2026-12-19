extends SceneTree
const Rider=preload("res://scripts/rider.gd")
var issues: Array[String]=[]
var workshop := "--e06-workshop" in OS.get_cmdline_user_args()
func _initialize() -> void:
	call_deferred("run")
func frame() -> void:
	await physics_frame
	await process_frame
func run() -> void:
	var path := "res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn" if workshop else "res://examples/breakwater_r74/BreakwaterR74ExpandedQA.tscn"
	var scene = load(path).instantiate()
	root.add_child(scene)
	var road: Node3D = scene.get_node("R74Terrain" if workshop else "Street")
	var surface: StaticBody3D = road.get_node("E06WorkshopCarriageway/Collision" if workshop else "E01 | crowned freight carriageway/Collision")
	var summaries: Array[Dictionary] = []
	for origin: float in ([16.0,29.0] if workshop else [27.0,41.4]):
		for side: float in [-1.25,1.25]:
			for direction: float in [-1.0,1.0]:
				var a := await ollie(road,surface,origin,side,direction,false)
				var b := await ollie(road,surface,origin,side,direction,true)
				var pass_gate: bool = a.trace == b.trace and b.air_frames > 35 and b.apex > .7 and b.landed
				if not pass_gate:
					issues.append("ollie contact separation or equivalence failure")
				summaries.append({"s":origin,"u":side,"direction":direction,"air_frames":b.air_frames,"apex_m":b.apex,"landed":b.landed,"byte_identical":a.trace==b.trace,"passed":pass_gate})
	# Real drop tested on two slabs attached to the SAME body, so only actual
	# separation (not changing collider ID) can prevent spurious reattachment.
	var ledge := StaticBody3D.new()
	root.add_child(ledge)
	box(ledge, Vector3(8,.30,8), Vector3(150,-.15,150))
	box(ledge, Vector3(12,.30,8), Vector3(160.42,-1.05,150))
	await frame()
	var a := await drop(ledge,false)
	var b := await drop(ledge,true)
	var drop_ok: bool = a.trace == b.trace and b.air_frames > 10 and b.landed_lower
	if not drop_ok:
		issues.append("actual drop masked or did not complete")
	print("E06_NEGATIVE_CONTROLS " if workshop else "E01_NEGATIVE_CONTROLS ",JSON.stringify({"issues":issues,"ollies":summaries,"drop":{"air_frames":b.air_frames,"landed_lower":b.landed_lower,"byte_identical":a.trace==b.trace,"passed":drop_ok}}))
	quit(0 if issues.is_empty() else 1)

func setup(start: Vector3, heading: Vector3, speed: float, surface: StaticBody3D, enabled: bool) -> SkateRider:
	var r := Rider.new()
	root.add_child(r)
	if enabled:
		r.rolling_contact_surface = surface
	r.reset_at(start)
	r.velocity = Vector3.ZERO
	for i in range(24):
		await frame()
	if not r.is_on_floor(): issues.append("setup did not reach floor")
	r.heading = heading
	r.velocity = heading*speed
	return r

func stamp(r: SkateRider) -> Array:
	return [r.position.x,r.position.y,r.position.z,r.velocity.x,r.velocity.y,r.velocity.z,r.is_on_floor(),r.is_on_wall()]

func ollie(road: Node3D,surface: StaticBody3D,s: float,u: float,dir: float,enabled: bool) -> Dictionary:
	var p: Vector3
	var q: Vector3
	if workshop:
		var center: Vector3 = road.call("r401_central_center_at",s)
		var right: Vector2 = road.call("r401_central_right_at",s)
		p=Vector3(center.x+u*right.x,float(road.call("r401_central_surface_y",s,u))+.302,center.z+u*right.y)
		var next: Vector3 = road.call("r401_central_center_at",s+dir*.5)
		var next_right: Vector2 = road.call("r401_central_right_at",s+dir*.5)
		q=next+u*Vector3(next_right.x,0,next_right.y)
	else:
		p=road.sample_position(s,u,road.road_height(s,u)+.302)
		q=road.sample_position(s+dir*.5,u,0.0)
	var heading := Vector3(q.x-p.x,0,q.z-p.z).normalized()
	var r := await setup(p,heading,2.6,surface,enabled)
	var y0 := r.position.y
	var trace: Array = []
	var apex := 0.0
	var air_frames := 0
	var landed := false
	r.jump_requested = true
	for f in 90:
		await frame()
		trace.append(stamp(r))
		if not r.is_on_floor():
			air_frames += 1
		apex=maxf(apex,r.position.y-y0)
		if air_frames>10 and r.is_on_floor():
			landed=true
			break
	r.queue_free()
	await frame()
	return {"trace":trace,"air_frames":air_frames,"apex":apex,"landed":landed}

func box(parent: Node3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size=size
	var node := CollisionShape3D.new()
	node.shape=shape
	node.position=at
	parent.add_child(node)

func drop(surface: StaticBody3D,enabled: bool) -> Dictionary:
	var r := await setup(Vector3(151,.302,150),Vector3.RIGHT,3.4,surface,enabled)
	var trace: Array=[]
	var air_frames:=0
	var landed_lower:=false
	for f in 160:
		await frame()
		trace.append(stamp(r))
		if not r.is_on_floor():
			air_frames += 1
		if r.position.y<.0 and r.is_on_floor():
			landed_lower=true
			break
	r.queue_free()
	await frame()
	return {"trace":trace,"air_frames":air_frames,"landed_lower":landed_lower}
