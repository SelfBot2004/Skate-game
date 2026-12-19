extends SceneTree
## Compare a closed freight district candidate against the checkpoint 11 scene in
## separate physics worlds. Deliberately exclude the new W6/LU02 footprints.
const BASE := "res://examples/breakwater_r74/BreakwaterR74BendQA.tscn"
const HEIGHT_ERROR_M := 0.00012
var issues: Array[String] = []
var checks := 0
var misses := 0
var max_drift := 0.0
var region_counts: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func require(condition: bool, detail: String) -> void:
	checks += 1
	if not condition and issues.size() < 25:
		issues.append(detail)

func _scene(path: String) -> Dictionary:
	var packed := load(path) as PackedScene
	if packed == null:
		return {}
	var view := SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var node := packed.instantiate() as Node3D
	view.add_child(node)
	return {"view":view,"stage":node}

func _sample(stage: Node3D, a: Vector3, b: Vector3, terrain_only: bool = false) -> Dictionary:
	var excluded: Array[RID] = []
	var world := stage.get_world_3d().direct_space_state
	# Furniture can obscure the original surface optically, but the tests in
	# nearby areas need the exact underlying authored/formation terrain.
	for i in 32:
		var q := PhysicsRayQueryParameters3D.create(a,b,1,excluded)
		var h := world.intersect_ray(q)
		if h.is_empty():
			return {}
		var owner := h.collider as StaticBody3D
		if owner == null:
			return {}
		var path := String(stage.get_path_to(owner))
		if not terrain_only or path.begins_with("R74Terrain/") or path.begins_with("StageK316/") or path.begins_with("H07/"):
			return {"position":h.position,"normal":h.normal,"body":path,"rid":h.rid}
		excluded.append(h.rid)
	return {}

func compare(label: String, base: Node3D, cand: Node3D, high: Vector3, low: Vector3, terrain_only: bool, body_identity: bool = true) -> void:
	var a := _sample(base,high,low,terrain_only)
	var b := _sample(cand,high,low,terrain_only)
	region_counts[label] = region_counts.get(label,0)+1
	if a.is_empty() or b.is_empty():
		misses += 1
		require(a.is_empty() and b.is_empty(),"%s changed support at %s" % [label,high])
		return
	var h: float = a.position.distance_to(b.position)
	max_drift = maxf(max_drift,h)
	require(h < HEIGHT_ERROR_M and a.normal.dot(b.normal) > 0.99998 and (not body_identity or a.body == b.body),
		"%s change at %s: %s/%s (%.3f mm)" % [label,high,a.body,b.body,h*1000.0])

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("res://"):
		printerr("Pass one closed candidate scene via -- res://...")
		quit(2)
		return
	var ref := _scene(BASE)
	var test := _scene(args[0])
	if ref.is_empty() or test.is_empty():
		printerr("Could not load A/B district worlds")
		quit(2)
		return
	var base: Node3D = ref.stage
	var cand: Node3D = test.stage
	for i in 3:
		await physics_frame
	for node: Node3D in [base,cand]:
		var macros := 0
		for body in node.find_children("*","StaticBody3D",true,false):
			macros += int(String(body.name).contains("Macro"))
		require(macros == 1,"%s macro collider count %d" % [node.name,macros])
		require(node.find_children("*","CharacterBody3D",true,false).is_empty(),"closed map gained a rider")

	var terr: Node3D = base.get_node("R74Terrain")
	require(terr.bend_generated,"control bend missing")
	for i in 81:
		for offset: float in [-1.63,-0.91,0.00,0.91,1.63]:
			var p := Vector3(-230.+offset,0., lerpf(168.02,217.47,float(i)/80.))
			compare("K3-16 straight",base,cand,p+Vector3.UP*3.5,p-Vector3.UP*6.,true)
	for i in 104:
		var s := lerpf(.012,terr.bend_length_m-.012,float(i)/103.)
		var p: Vector3 = terr.bend_center_at(s)
		var a: Vector3 = terr.bend_center_at(maxf(0,s-.12))
		var b: Vector3 = terr.bend_center_at(minf(terr.bend_length_m,s+.12))
		var lateral := Vector3(a.z-b.z,0,b.x-a.x).normalized()
		for off: float in [-1.69,-1.,0.,1.,1.69]:
			var t := p+lateral*off
			compare("K3-16 bend",base,cand,t+Vector3.UP*2.5,t-Vector3.UP*3.,true)
	for i in 37:
		for j in 31:
			var p := Vector3(lerpf(-133.983,-89.017,float(i)/36.),0.,lerpf(211.017,252.993,float(j)/30.))
			compare("Y04 workshop pad",base,cand,p+Vector3.UP*3.,p-Vector3.UP*3.,true)
	for z: float in [212.4,213.1,214.2,215.0,216.2,217.1,217.6]:
		for y: float in [.9,1.3,1.7,1.85]:
			compare("Y04 gate",base,cand,Vector3(-84,y,z),Vector3(-90,y,z),false)
	for z: float in [167.2,168.9,176.,193.,213.4]:
		for y: float in [.88,1.3,1.7]:
			compare("H03 west guard",base,cand,Vector3(-227.5,y,z),Vector3(-225.5,y,z),false)
	for x: float in [-224.8,-221.8,-218.6,-214.6,-211.6]:
		for y: float in [1.1,1.4,1.65]:
			compare("H03 north guard",base,cand,Vector3(x,y,164),Vector3(x,y,167),false)
	for i in 47:
		for z_offset: float in [.014,.642,1.284,-.72,-1.32]:
			var p := Vector3(lerpf(-129.9,-103.1,float(i)/46.),0., -36.5+z_offset)
			compare("E01 protected ground south",base,cand,p+Vector3.UP*3.5,p-Vector3.UP*4.5,true)
	for x: float in [-204.5,-190.5,-184.8,-178.,-172.,-167.6,-160.9]:
		for z: float in [242.5,247.7,252.4,257.6,261.2,265.0,269.5]:
			var p := Vector3(x,0,z)
			compare("H07 protected terrain",base,cand,p+Vector3.UP*5.,p-Vector3.UP*4.5,true)

	# Negative control: raise a small known piece of formation in the isolated
	# candidate world and see it as genuine new floor before removing it.
	var witness := Vector3(-230,0,194)
	var high := witness+Vector3.UP*4.
	var low := witness-Vector3.UP*4.
	var old := _sample(cand,high,low,true)
	require(not old.is_empty(),"negative control missing old support")
	if not old.is_empty():
		var body := StaticBody3D.new()
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(.4,.08,.4)
		shape_node.shape = shape
		body.name = "QA_Duplicate"
		cand.get_node("R74Terrain").add_child(body)
		body.global_position = old.position + Vector3.UP*.145
		body.add_child(shape_node)
		await physics_frame
		await physics_frame
		var duplicate := _sample(cand,high,low,true)
		require(not duplicate.is_empty() and duplicate.position.y > old.position.y+.1,"detector did not report inserted duplicate")
		body.queue_free()
		await physics_frame
		await physics_frame
		compare("negative removal recovery",base,cand,high,low,true)
	print("R74_FREIGHT_RETENTION ",JSON.stringify({"scene":args[0],"checks":checks,"regions":region_counts,
		"empty_witnesses":misses,"max_change_mm":max_drift*1000.,"failures":issues}))
	ref.view.queue_free()
	test.view.queue_free()
	await process_frame
	quit(0 if issues.is_empty() else 1)
