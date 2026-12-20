extends "res://examples/breakwater_r74/n04_va_y04/held_grade.gd"
## Detached construction specimen: this script must not be put on a terrain host.
const WALK := "res://examples/breakwater_r74/n04_va_y04_integrated/closed-path-grade.json"
var walk: Dictionary
var ramp_faces := PackedVector3Array()
var retained_faces := PackedVector3Array()
var approved := false

func _ready() -> void:
	if get_parent() != get_tree().root:
		push_error("N04/VA-Y04 integrated specimen must be isolated")
		return
	super._ready()
	if paved == null or holds.size() != 3:
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(WALK))
	if not parsed is Dictionary or parsed.get("scope") != "DETACHED_CAPPED_SINGLE_OWNER_NO_LEDGER_CREDIT":
		push_error("Invalid isolated N04 footway data")
		return
	walk = parsed
	var ramp_rows: Array = walk.ramps
	for rows: Array in ramp_rows:
		for i: int in range(1, rows.size()):
			var a: Array = rows[i - 1]
			var b: Array = rows[i]
			for j: int in range(1, a.size()):
				append_face(ramp_faces, v3(a[j - 1]), v3(a[j]), v3(b[j - 1]))
				append_face(ramp_faces, v3(a[j]), v3(b[j]), v3(b[j - 1]))
	var retained_edge: Array[Vector3] = []
	for face: Array in walk.retained_native_va_faces:
		append_face(retained_faces, v3(face[0]), v3(face[1]), v3(face[2]))
		for raw: Array in face:
			var p := v3(raw)
			if absf(p.x + 85.) < .0001 and p not in retained_edge:
				retained_edge.append(p)
	retained_edge.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	if retained_edge.size() < 2:
		push_error("Could not locate west end of clipped driveway")
		return
	var end_a: Vector3 = retained_edge.front()
	var end_b: Vector3 = retained_edge.back()
	var end_axis := Vector2(end_b.x - end_a.x, end_b.z - end_a.z).normalized()
	add_box(end_a.lerp(end_b, .5), end_axis, end_a.distance_to(end_b) + .08)
	for row: Array in [ramp_rows[0][0], ramp_rows[1][-1]]:
		var left := v3(row[0])
		var right := v3(row[-1])
		add_box(left.lerp(right, .5), Vector2(right.x - left.x, right.z - left.z).normalized(), 1.88)
	var shape := paved.get_child(0).shape as ConcavePolygonShape3D
	var all := shape.get_faces()
	all.append_array(ramp_faces)
	all.append_array(retained_faces)
	shape.set_faces(all)
	add_visual(ramp_faces, "BroomConcreteWalk", Color("#aab0ac"))
	add_visual(retained_faces, "RetainedDriveway", Color("#46494b"))
	approved = true

func append_face(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	out.append(a)
	if (b - a).cross(c - a).y < 0.:
		out.append(b)
		out.append(c)
	else:
		out.append(c)
		out.append(b)

func add_visual(faces: PackedVector3Array, label: String, colour: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in faces:
		surface.set_uv(Vector2(p.x, p.z) * .4)
		surface.add_vertex(p)
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = .96
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = surface.commit()
	view.material_override = material
	add_child(view)
