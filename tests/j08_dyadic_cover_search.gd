extends SceneTree
const Q := "res://docs/breakwater-docks/qa/j08-native-macro-"

func _initialize() -> void:
	run.call_deferred()

func read_report(suffix: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Q+suffix+".json"))

func vec(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2])

func xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func add_fixture(source: Dictionary, replacements: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	var faces := PackedVector3Array()
	for f: Dictionary in source.faces:
		var key := str(int(f.source_triangle))
		var tris: Array = replacements[key].triangles_world_float32 if replacements.has(key) else [f.local]
		for t: Array in tris:
			for v: Array in t:
				faces.append(vec(v))
	shape.set_faces(faces)
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	root.add_child(body)
	return body

func run() -> void:
	var source := read_report("source")
	var request := read_report("request")
	var plan := read_report("plan")
	var report := {"variants":[]}
	var variants: Array = [["original",{}],["once_per_face",plan.replacements]]
	var path := OS.get_environment("J08_DYADIC_VARIANTS")
	variants.append_array(JSON.parse_string(FileAccess.get_file_as_string(path)))
	var dyadic := JSON.parse_string(FileAccess.get_file_as_string("res://docs/breakwater-docks/qa/j08-native-dyadic-witness-coupon.json")) as Dictionary
	variants.append(["dyadic_coupon_only", dyadic.replacements])
	for config: Array in variants:
		var body := add_fixture(source, config[1])
		for n in 3:
			await physics_frame
		var wrong: Array = []
		for w: Dictionary in request.witnesses:
			var p := vec(w.old[3])
			var h := root.world_3d.direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(Vector3(p.x,10.0,p.z),Vector3(p.x,-5.0,p.z),1))
			if h.is_empty():
				wrong.append({"index":w.index,"missing":true})
			elif h.position != p or h.normal != vec(w.old[4]):
				wrong.append({"index":w.index,"original_y":p.y,"replay_y":h.position.y,
					"delta_mm":(h.position.y-p.y)*1000.0,
					"original_normal":w.old[4],"replay_normal":xyz(h.normal)})
		report.variants.append({"variant":config[0],"samples":request.witnesses.size(),"mismatches":wrong})
		body.free()
		for n in 3:
			await physics_frame
	print("J08_MACRO_COMPACT ",JSON.stringify(report,"",true,true))
	quit(int(not report.variants[0].mismatches.is_empty() or not report.variants[1].mismatches.is_empty()))
