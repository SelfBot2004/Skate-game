extends SceneTree
const QA := preload("res://examples/breakwater_r74/BreakwaterR74H07QAPreview.tscn")
const COPED := preload("res://examples/breakwater_r74/BreakwaterR74H07CopedQA.tscn")
var checks := 0
var failed: Array[String] = []
var space: PhysicsDirectSpaceState3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok and failed.size() < 30:
		failed.append(what)

func ray(p: Vector2, layer: int) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,5.0,p.y), Vector3(p.x,-3.0,p.y), layer))

func _run() -> void:
	var stage := (COPED if OS.get_cmdline_user_args().has("--coped") else QA).instantiate()
	root.add_child(stage)
	await physics_frame
	var terrain = stage.get_node("R74Terrain")
	_check(terrain.generated and terrain.tie_generated and terrain.t34_generated, "terrain, E01 and T34 assembled")
	if not terrain.t34_generated:
		print(failed)
		quit(1)
		return
	var site := stage.get_node("T34Site") as Node3D
	var terrace := site.get_node("T34StepUp") as Node3D
	terrain.get_node("MacroFormationCollision").collision_layer = 1
	site.get_node("T34Pad/Collision").collision_layer = 2
	site.get_node("T34Feather/Collision").collision_layer = 4
	for node in ["T34Launch","T34Landing"]:
		terrace.get_node(node).collision_layer = 8
	terrace.get_node("T34SideClosures").collision_layer = 16
	await physics_frame
	await physics_frame
	space = root.world_3d.direct_space_state
	var maximum := 0.0
	var outer_probes := 0
	var inner_probes := 0
	var reserved: Rect2 = terrain.RESERVE
	var flat: Rect2 = terrain.PAD
	for i in 69:
		for j in 113:
			var p := reserved.position - Vector2(.05,.05) + Vector2((i+.318)/69.,(j+.457)/113.)*(reserved.size+Vector2(.1,.1))
			var hits := 0
			for layer in [1,2,4,8]:
				hits += int(not ray(p,layer).is_empty())
			_check(hits == 1,"exactly one terrain/pad/feather/ride surface at %s: %d"%[p,hits])
	for k in range(2):
		for p in [reserved,flat]:
			for i in 70:
				var t := (i+.444)/70.
				var from: Vector2
				var inward: Vector2
				if k == 0:
					from = Vector2(p.position.x if i%2==0 else p.end.x, lerpf(p.position.y,p.end.y,t))
					inward = Vector2.RIGHT if i%2==0 else Vector2.LEFT
				else:
					from = Vector2(lerpf(p.position.x,p.end.x,t),p.position.y if i%2==0 else p.end.y)
					inward = Vector2.DOWN if i%2==0 else Vector2.UP
				# At east ramp side the original module is raised. Horizontal
				# closure is checked below; compare flat pad seam only elsewhere.
				if p == flat and k == 0 and inward.x < 0 and (from.y > 261.5 and from.y < 262.65 or from.y > 263.3 and from.y < 267.0):
					continue
				var a := ray(from-inward*.012, 1 if p==reserved else 4)
				var b := ray(from+inward*.012, 4 if p==reserved else 2)
				var delta := absf(a.position.y-b.position.y) if not (a.is_empty() or b.is_empty()) else INF
				maximum = maxf(maximum,delta)
				_check(delta < .0011,"edge height break at %s: %f"%[from,delta])
				outer_probes += int(p==reserved)
				inner_probes += int(p==flat)
	for x: float in [.75,2.2,2.8,3.5,4.5]:
		for origin_z: float in [-2.1,2.1]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(site.to_global(Vector3(x,.06,origin_z)),site.to_global(Vector3(x,.06,0.0)),16))
			_check(not hit.is_empty(),"side is physically closed at %.2f %.2f" % [x,origin_z])
	for p in [Vector2(-195,190),Vector2(-465,200),Vector2(0,220)]:
		_check(ray(p,1).is_empty(),"original excavations and basin remain open")
	print("H07_T34_GEOMETRY ",JSON.stringify({"checks":checks,"failures":failed,"dense_probes":69*113,"inner_seams":inner_probes,"outer_seams":outer_probes,"max_seam_m":maximum,"stats":terrain.stats}))
	quit(0 if failed.is_empty() else 1)
