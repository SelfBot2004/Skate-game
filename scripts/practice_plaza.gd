extends Node3D
## Isolated second course. The origin, spawns and bounds are explicit; no saves.
## Tilt-free placement only, so bounds are axis aligned in local coordinates.
const WIDTH := 82.0
const FRONT := 116.0
const GROUND_RENDER_OFFSET_M := -0.035
const REAR := -28.0
const GROUND := preload("res://art/materials/park_ground.tres")
const CONCRETE := preload("res://art/materials/ramp_concrete.tres")
const EDGE := Color("ffd385")
const FENCE := Color("344759")
const LANES: Array[Vector4] = [
	Vector4(-25.0, 2.4, 16.0, 0.8),
	Vector4(0.0, 4.2, 23.0, 1.45),
	Vector4(25.0, 5.2, 28.0, 2.1)
]
const LANE_NAMES := ["Banks", "Air Lane", "High Air"]
const LANE_TINTS := [Color("abdfcb"), Color("93cced"), Color("f7c082")]
var built := false

func spawn_point(line: int) -> Vector3:
	var spec := LANES[clampi(line, 0, LANES.size() - 1)]
	return to_global(Vector3(spec.x, spec.y + 0.37, -9.0))

func contains_world(p: Vector3) -> bool:
	if not p.is_finite():
		return false
	var q := to_local(p)
	return absf(q.x) < WIDTH * 0.5 and q.z > REAR and q.z < FRONT and q.y > -5.0 and q.y < 65.0

func build() -> void:
	if built:
		return
	built = true
	var span := FRONT - REAR
	var ground_fill := GROUND.duplicate() as StandardMaterial3D
	ground_fill.uv1_scale = Vector3(WIDTH / 4.0, span / 6.0, 1.0)
	# Keep visual ground below the flat, y=0 lane aprons. The collision
	# plane remains at y=0 so all steering, returns and landing physics stay unchanged.
	_box(Vector3(0.0, -0.50, (FRONT + REAR) * 0.5), Vector3(WIDTH, 1.0, span),
		ground_fill, true, GROUND_RENDER_OFFSET_M)
	# Low solid bumpers mark the edges; above them an enclosure is visible without
	# extra complex collision. Every lane has a flat return/bypass on both sides.
	for x in [-39.7, 39.7]:
		_box(Vector3(x, 0.38, (FRONT + REAR) * 0.5), Vector3(0.8, 0.76, span - 2.0), FENCE, true)
		_box(Vector3(x, 1.55, (FRONT + REAR) * 0.5), Vector3(0.22, 0.2, span - 2.0), FENCE, false)
	for z in [REAR + 1.0, FRONT - 1.0]:
		_box(Vector3(0.0, 0.38, z), Vector3(WIDTH - 2.0, 0.76, 0.8), FENCE, true)
		_box(Vector3(0.0, 1.55, z), Vector3(WIDTH - 2.0, 0.2, 0.22), FENCE, false)
	for i in LANES.size():
		_add_line(i)
	_add_court_paint()

func _add_line(index: int) -> void:
	var spec := LANES[index]
	var profile: Array[Vector2] = [Vector2(-17.0, spec.y), Vector2(0.0, spec.y)]
	var descent_steps := ceili(spec.z / 0.46)
	for i in range(1, descent_steps + 1):
		var t := float(i) / float(descent_steps)
		profile.append(Vector2(spec.z * t, spec.y * 0.5 * (1.0 + cos(PI * t))))
	var start := spec.z + 11.0
	profile.append(Vector2(start, 0.0))
	var rise_length := 7.0 + float(index) * 0.7
	for i in range(1, 20):
		var t := float(i) / 19.0
		profile.append(Vector2(start + rise_length * t, spec.w * t * t))
	var end := start + rise_length
	# Smooth slope at both ends, a gentle roll-over at low speed and airborne
	# release if approached with enough momentum. Final runout is unobstructed.
	var crest := 9.0 + float(index) * 2.0
	for i in range(1, 29):
		var u := float(i) / 28.0
		var u2 := u * u
		var u3 := u2 * u
		var y := (2.0 * u3 - 3.0 * u2 + 1.0) * spec.w + (u3 - 2.0 * u2 + u) * 2.0 * spec.w / rise_length * crest
		profile.append(Vector2(end + crest * u, y))
	var width := 5.2 + float(index)
	_strip(profile, spec.x - width, spec.x + width, 0.0, CONCRETE, true)
	var stripe := _material(LANE_TINTS[index])
	_strip(profile, spec.x - width, spec.x - width + 0.24, 0.013, stripe, false)
	_strip(profile, spec.x + width - 0.24, spec.x + width, 0.013, stripe, false)
	# This wall closes the exposed rear of each elevated starting platform.
	_box(Vector3(spec.x, spec.y * 0.5, -17.05), Vector3(width * 2.0, spec.y, 0.5), CONCRETE, false)
	var sign := Vector3(spec.x + width - 1.3, spec.y + 1.62, -1.8)
	_box(sign - Vector3.UP * 0.77, Vector3(0.15, 1.65, 0.16), FENCE, false)
	_box(sign, Vector3(2.5, 0.88, 0.13), Color("192a3a"), false)
	var marker := Label3D.new()
	marker.text = LANE_NAMES[index]
	marker.font_size = 48
	marker.pixel_size = 0.005
	marker.modulate = LANE_TINTS[index]
	marker.outline_size = 0
	marker.position = sign - Vector3(0, 0, 0.071)
	marker.rotation.y = PI
	marker.double_sided = false
	marker.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	add_child(marker)

## Flat runout markings and the two unobstructed return lanes are one mesh.
## Painting only: do not put shapes in the landing or return paths.
func _add_court_paint() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LANES.size():
		var spec := LANES[i]
		var width := 5.2 + float(i)
		var crest_end := spec.z + 27.0 + float(i) * 2.7
		for z in range(ceili(crest_end + 1.0), 100, 7):
			for side: float in [-1.0, 1.0]:
				_paint_rect(st, spec.x + side * width, z, 0.23, 2.7, LANE_TINTS[i])
		for z in [101.0, 102.2, 103.4]:
			_paint_rect(st, spec.x, z, 2.0 * width, 0.36, EDGE)
	for x: float in [-12.5, 12.5]:
		for z in range(-13, 102, 13):
			# Return chevrons point back towards the elevated start platforms.
			_paint_triangle(st, Vector2(x, z - 1.4), Vector2(x - 1.1, z + 0.55),
				Vector2(x + 1.1, z + 0.55), Color("96a9b0"))
	var paint := _material(Color.WHITE)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	_render(st.commit(), Vector3.ZERO, paint)

func _paint_rect(st: SurfaceTool, x: float, z: float, width: float, length: float, tint: Color) -> void:
	var a := Vector2(x - width * 0.5, z - length * 0.5)
	var b := Vector2(x + width * 0.5, z - length * 0.5)
	var c := Vector2(x + width * 0.5, z + length * 0.5)
	var d := Vector2(x - width * 0.5, z + length * 0.5)
	_paint_triangle(st, a, b, c, tint)
	_paint_triangle(st, a, c, d, tint)

func _paint_triangle(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, tint: Color) -> void:
	for vertex: Vector2 in [a, b, c]:
		st.set_color(tint)
		st.add_vertex(Vector3(vertex.x, 0.022, vertex.y))

func _strip(points: Array[Vector2], left: float, right: float, raise_by: float, material: Material, collider: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var la := Vector3(left, a.y + raise_by, a.x)
		var ra := Vector3(right, a.y + raise_by, a.x)
		var lb := Vector3(left, b.y + raise_by, b.x)
		var rb := Vector3(right, b.y + raise_by, b.x)
		for point: Vector3 in [la, ra, lb, ra, rb, lb]:
			st.set_uv(Vector2(point.x / 4.0, point.z / 4.0))
			st.add_vertex(point)
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	_render(mesh, Vector3.ZERO, material)
	if collider:
		var shape := mesh.create_trimesh_shape()
		shape.backface_collision = true
		_collision(shape, Vector3.ZERO)

func _box(p: Vector3, size: Vector3, fill: Variant, collider: bool, visual_y_offset := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_render(mesh, p + Vector3.UP * visual_y_offset, fill if fill is Material else _material(fill))
	if collider:
		var shape := BoxShape3D.new()
		shape.size = size
		_collision(shape, p)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func _render(mesh: Mesh, p: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = p
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _collision(shape: Shape3D, p: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = p
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	add_child(body)
