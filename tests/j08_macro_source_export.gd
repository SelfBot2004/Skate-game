extends SceneTree
## Read-only export of original native macro faces by source ordinal.
const BASE := "res://examples/breakwater_r74/n03_compact_batch/N03CompactApproachesQA.tscn"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var request_path := OS.get_environment("J08_MACRO_REQUEST")
	var output_path := OS.get_environment("J08_MACRO_EXPORT")
	if request_path.is_empty() or output_path.is_empty() or not FileAccess.file_exists(request_path):
		quit(2)
		return
	var request: Variant = JSON.parse_string(FileAccess.get_file_as_string(request_path))
	if not request is Dictionary or not request.get("bounds") is Array or request.bounds.size() != 4:
		quit(2)
		return
	var b: Array = request.bounds
	var window := Rect2(float(b[0]), float(b[1]), float(b[2])-float(b[0]), float(b[3])-float(b[1]))
	if not window.has_area():
		quit(2)
		return
	var host := (load(BASE) as PackedScene).instantiate()
	root.add_child(host)
	for i in 12:
		await physics_frame
	var holds := host.get_node("RoadBatchHolds")
	var body := host.get_node("R74Terrain/MacroFormationCollision") as StaticBody3D
	if not holds.closed_ready or body.get_child_count() != 1:
		quit(1)
		return
	var node := body.get_child(0) as CollisionShape3D
	if not node.shape is ConcavePolygonShape3D:
		quit(1)
		return
	var faces: PackedVector3Array = node.shape.get_faces()
	var rows: Array = []
	for i in range(0, faces.size(), 3):
		var world: Array = []
		var local: Array = []
		var footprint := Rect2()
		for j in 3:
			var p := node.to_global(faces[i+j])
			var xz := Vector2(p.x, p.z)
			footprint = Rect2(xz, Vector2.ZERO) if j == 0 else footprint.expand(xz)
			world.append([p.x,p.y,p.z])
			var v := faces[i+j]
			local.append([v.x,v.y,v.z])
		if footprint.intersects(window, true):
			rows.append({"source_triangle":i/3,"world":world,"local":local})
	var out := FileAccess.open(output_path, FileAccess.WRITE)
	if out == null or rows.is_empty():
		quit(1)
		return
	out.store_line(JSON.stringify({"source_shape_total_triangles":faces.size()/3,
		"bounds":b,"faces":rows}, "", true, true))
	out.close()
	quit()
