extends SceneTree
const Q := "res://docs/breakwater-docks/qa/j08-native-macro-request.json"

func _initialize() -> void:
	run.call_deferred()

func read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func vec(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func sample(faces: Array, points: Dictionary, ids: Array) -> Dictionary:
	var body := StaticBody3D.new()
	var node := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	var packed := PackedVector3Array()
	for f: Array in faces:
		for p: Array in f:
			packed.append(vec(p))
	shape.set_faces(packed)
	node.shape=shape
	body.add_child(node)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var exact: Array = []
	var hit: Array = []
	for witness: Variant in ids:
		var w: Array = points[int(witness)]
		var p := vec(w[3])
		var h := root.world_3d.direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(Vector3(p.x,10.0,p.z),Vector3(p.x,-5.0,p.z),1))
		if not h.is_empty():
			hit.append(int(witness))
			if h.position == p and h.normal == vec(w[4]):
				exact.append(int(witness))
	body.free()
	await physics_frame
	await physics_frame
	return {"hit":hit,"exact":exact}

func run() -> void:
	var cases: Variant = read_json(OS.get_environment("J08_BISECTION_INPUT"))
	var request: Dictionary = read_json(Q)
	var points := {}
	for w: Dictionary in request.witnesses:
		points[int(w.index)] = w.old
	if cases.has("faces"):
		var verdict := await sample(cases.faces, points, points.keys())
		print("J08_BISECTION_COMBINED ",JSON.stringify(verdict))
	else:
		var result := {}
		for i in cases.cases.size():
			var row: Dictionary = cases.cases[i]
			result[str(i)] = await sample([row.face], points, row.witnesses)
		print("J08_BISECTION_OPTIONS ",JSON.stringify(result))
	quit()
