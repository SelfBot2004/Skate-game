extends Node3D
## Original Breakwater Docks: dry inland yard, two skill lines and one continuous circuit.

const LANE_NAMES := ["Quay Circuit", "Loading Docks", "Crane Transfer", "Grind Rail"]
var _grind_body: StaticBody3D
const WIDTH := 108.0
const DEPTH := 122.0
const LOOP_RADIUS := 25.0
const LOOP_STRAIGHT := 50.0
const LOOP_ARC := PI * LOOP_RADIUS
const LOOP_LENGTH := 2.0 * (LOOP_STRAIGHT + LOOP_ARC)
const DOCK_X := -8.0
const SIGNAL_X := 8.0
const SIGNAL_LIP_Z := 3.0
const SIGNAL_CATCH_MIN_Z := 5.0
const SIGNAL_CATCH_MAX_Z := 31.0
const GROUND := preload("res://art/materials/park_ground.tres")
const DOCK_CONTAINER := preload("res://art/docks_props/super-low-poly-container.glb")
const CONCRETE := preload("res://art/materials/ramp_concrete.tres")
const STEEL := Color("394e62")
const BRICK := Color("93614f")
const GOLD := Color("e0ad69")
const AQUA := Color("a4dfd3")
const QUAY_PAINT := Color("b9dfe6")
const BYPASS_PAINT := Color("ffe8ae")
const DOCK_BAY_PAINT := Color("91c2ba")
const DOCK_BAY_ENTRY := Color("dbb878")
var built := false
var _crane_sign: Label3D

func spawn_point(index: int) -> Vector3:
	var pos := Vector3(-25.0, 0.37, -24.0)
	if index == 1:
		pos = Vector3(DOCK_X, 0.37, -37.0)
	elif index >= 2:
		pos = Vector3(SIGNAL_X, 5.17, -37.0)
	if index == 3:
		pos = Vector3(17.0, 0.37, -37.0)
	return to_global(pos)

func warehouse_roof_spawn() -> Vector3:
	return to_global(Vector3(-44.0, 11.37, -24.0))

func grind_line_world() -> Dictionary:
	return {"start": to_global(Vector3(17, 0.56, -27)), "end": to_global(Vector3(17, 0.56, -19)), "body": _grind_body}

func spawn_heading(_index: int) -> Vector3:
	return (global_basis * Vector3.BACK).normalized()

func contains_world(p: Vector3) -> bool:
	if not p.is_finite():
		return false
	var q := to_local(p)
	return absf(q.x) < WIDTH * 0.5 and absf(q.z) < DEPTH * 0.5 and q.y > -5.0 and q.y < 35.0

static func loop_point(progress: float) -> Vector3:
	var s := fposmod(progress, LOOP_LENGTH)
	if s < LOOP_STRAIGHT:
		return Vector3(-LOOP_RADIUS, 0.0, s - LOOP_STRAIGHT * 0.5)
	s -= LOOP_STRAIGHT
	if s < LOOP_ARC:
		var t := s / LOOP_RADIUS
		return Vector3(-LOOP_RADIUS * cos(t), 0.0, LOOP_STRAIGHT * 0.5 + LOOP_RADIUS * sin(t))
	s -= LOOP_ARC
	if s < LOOP_STRAIGHT:
		return Vector3(LOOP_RADIUS, 0.0, LOOP_STRAIGHT * 0.5 - s)
	s -= LOOP_STRAIGHT
	var t := s / LOOP_RADIUS
	return Vector3(LOOP_RADIUS * cos(t), 0.0, -LOOP_STRAIGHT * 0.5 - LOOP_RADIUS * sin(t))

func build() -> void:
	if built:
		return
	built = true
	var asphalt := GROUND.duplicate() as StandardMaterial3D
	asphalt.uv1_scale = Vector3(WIDTH / 4.0, DEPTH / 6.0, 1.0)
	_box(Vector3(0.0, -0.525, 0.0), Vector3(WIDTH, 1.0, DEPTH), asphalt)
	_box_collider(Vector3(0.0, -0.5, 0.0), Vector3(WIDTH, 1.0, DEPTH))
	var steel := _material(STEEL)
	var brick := _material(BRICK)
	var gold := _material(GOLD)
	var aqua := _material(AQUA)
	for x: float in [-52.8, 52.8]:
		_solid(Vector3(x, 0.39, 0.0), Vector3(0.7, 0.78, DEPTH - 1.5), steel)
	for z: float in [-59.8, 59.8]:
		_solid(Vector3(0.0, 0.39, z), Vector3(WIDTH - 1.6, 0.78, 0.7), steel)
	# Warehouse, off-line container stack and loading crane landmark do not obscure the circuit.
	_solid(Vector3(-44.0, 5.5, -19.0), Vector3(11.0, 11.0, 30.0), brick)
	# Keep the thin cap above the y=11 roof face rather than drawing coplanar.
	# Side overhang hides the seam without changing the warehouse collision.
	_box(Vector3(-44.0, 11.01, -19.0), Vector3(11.25, 0.12, 30.24), steel)
	_box(Vector3(-38.47, 1.05, -30.0), Vector3(0.08, 2.1, 1.03), steel)
	var glazing := _material(Color("90bfc4"))
	for z: float in [-23.0, -15.0, -7.5]:
		_box(Vector3(-38.48, 1.8, z), Vector3(0.08, 3.6, 4.1), steel)
		_box(Vector3(-38.46, 7.1, z), Vector3(0.09, 1.6, 4.2), glazing)
	for z: float in [-12.0, 12.0]:
		_container_stack_piece(Vector3(44.0, 1.3, z), Vector3(6.2, 2.6, 15.0), brick if z < 0.0 else steel)
		_container_stack_piece(Vector3(44.2, 3.91, z + 0.25), Vector3(6.1, 2.6, 14.3), aqua if z < 0.0 else gold)
	for z: float in [-49.0, -39.5]:
		_solid(Vector3(39.3, 4.1, z), Vector3(0.75, 8.2, 0.75), steel)
	_box(Vector3(39.3, 8.1, -44.25), Vector3(3.5, 0.65, 12.1), gold)
	_box(Vector3(44.2, 7.98, -44.25), Vector3(10.0, 0.57, 0.67), gold)
	_add_skill_lines()
	_add_east_service_return()
	var roof: Array[Vector2] = [Vector2(-4.0, 11.0)]
	_segment(roof, Vector2(34.0, 0.0))
	_deck(roof, -44.0, 5.5, AQUA)
	_add_grind_rail(steel, gold)
	_add_paint()
	_sign("QUAY CIRCUIT", Vector3(-29.5, 1.7, -16.0), QUAY_PAINT)
	_sign("LOADING DOCKS", Vector3(DOCK_X - 4.5, 1.7, -26.0), AQUA)
	_crane_sign = _sign("CRANE TRANSFER", Vector3(SIGNAL_X + 5.0, 6.4, -27.7), GOLD)
	_sign("FLAT BYPASS", Vector3(0.0, 2.2, -19.5), BYPASS_PAINT)
	_sign("OLLIE", Vector3(19.1, 1.45, -31.5), GOLD)

# Scale the original low-cost two-surface prop into the unchanged yard volume.
# The physics never uses imported render triangles.
func _container_stack_piece(center: Vector3, size: Vector3, fallback: Material) -> void:
	var render := DOCK_CONTAINER.instantiate() as Node3D
	if not is_instance_valid(render):
		_solid(center, size, fallback)
		return
	# Doors face the service opening, with only the north upper box reversed.
	if center.z > 0.0 and center.y > 2.0:
		render.rotate_y(PI)
	var bounds := _container_render_bounds(render, Transform3D.IDENTITY)
	if not bounds.size.is_finite() or minf(bounds.size.x, minf(bounds.size.y, bounds.size.z)) <= 0.0001:
		render.free()
		_solid(center, size, fallback)
		return
	var fitted := Node3D.new()
	fitted.name = "TexturedDockContainer_%s_%s" % ["Upper" if center.y > 2.0 else "Lower", "North" if center.z > 0.0 else "South"]
	add_child(fitted)
	fitted.scale = size / bounds.size
	fitted.position = center - bounds.get_center() * fitted.scale
	fitted.add_child(render)
	var tint := Color("c1b7ac") if center.z > 0.0 else (Color("e4c0a5") if center.y > 2.0 else Color.WHITE)
	for mesh_node in render.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		for surface_index in mesh_instance.get_surface_override_material_count():
			var original := mesh_instance.get_active_material(surface_index) as StandardMaterial3D
			if original == null:
				continue
			var finish := original.duplicate() as StandardMaterial3D
			finish.albedo_color *= tint
			mesh_instance.set_surface_override_material(surface_index, finish)
	_box_collider(center, size)

func _container_render_bounds(node: Node3D, parent: Transform3D) -> AABB:
	var current := parent * node.transform
	var result := AABB()
	if node is MeshInstance3D and is_instance_valid(node.mesh):
		result = current * node.get_aabb()
	for child: Node in node.get_children():
		if child is not Node3D:
			continue
		var other := _container_render_bounds(child as Node3D, current)
		if other.has_volume():
			result = result.merge(other) if result.has_volume() else other
	return result

func _add_grind_rail(steel: Material, gold: Material) -> void:
	var pos := Vector3(17.0, 0.505, -23.0)
	var size := Vector3(0.11, 0.11, 8.0)
	_box(pos, size, gold)
	var shape := BoxShape3D.new()
	shape.size = size
	_grind_body = StaticBody3D.new()
	_grind_body.position = pos
	_grind_body.collision_layer = 16
	_grind_body.collision_mask = 0
	_grind_body.add_to_group("grind_rail")
	add_child(_grind_body)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	_grind_body.add_child(collision)
	for z: float in [-26.0, -23.0, -20.0]:
		_box(Vector3(17.0, 0.24, z), Vector3(0.1, 0.48, 0.11), steel)

func _add_skill_lines() -> void:
	# Small pallet island → raised loading dock → grounded north apron.
	var docks: Array[Vector2] = [Vector2(-24.0, 0.0)]
	for p: Vector2 in [Vector2(-19.5, 0.54), Vector2(-11, 0.54), Vector2(-6, 0),
		Vector2(3.5, 0.96), Vector2(14, 0.96), Vector2(24, 0)]:
		_segment(docks, p)
	_deck(docks, DOCK_X, 3.45, AQUA, true)
	# Crane-side stack drop → compression → transfer. An 8.3m-wide smooth rollover
	# also works at low speed; the catch flares to 12.2m. Centre ground stays open.
	var approach: Array[Vector2] = [Vector2(-43.0, 4.8)]
	for p: Vector2 in [Vector2(-27, 4.8), Vector2(-9, 0), Vector2(-3, 0)]:
		_segment(approach, p)
	for i in range(1, 21):
		var t := float(i) / 20.0
		approach.append(Vector2(-3.0 + 6.0 * t, 1.02 * t * t))
	for i in range(1, 25):
		var t := float(i) / 24.0
		var t2 := t * t
		var t3 := t2 * t
		var y := (2.0 * t3 - 3.0 * t2 + 1.0) * 1.02 + (t3 - 2.0 * t2 + t) * 0.34 * 8.0
		approach.append(Vector2(SIGNAL_LIP_Z + 8.0 * t, y))
	_deck(approach, SIGNAL_X, 4.15, GOLD)
	var catch: Array[Vector2] = [Vector2(11, 0)]
	for p: Vector2 in [Vector2(16, 0.25), Vector2(21, 0.25), Vector2(29, 0)]:
		_segment(catch, p)
	_deck(catch, SIGNAL_X, 6.1, GOLD)

func _add_east_service_return() -> void:
	var run: Array[Vector2] = [Vector2(-11.0, 0.0)]
	for p: Vector2 in [Vector2(-6, 0.63), Vector2(0.5, 0.63), Vector2(5.0, 0.0), Vector2(8.0, 0.0), Vector2(12.5, 0.88), Vector2(15.0, 0.88), Vector2(22.0, 0.0)]:
		_segment(run, p)
	_deck(run, 32.5, 2.4, Color("c47e51"))
	_sign("SERVICE RETURN", Vector3(36.7, 1.85, 24.5), GOLD)

func _segment(points: Array[Vector2], end: Vector2) -> void:
	var start: Vector2 = points.back()
	var n := 1 if is_equal_approx(start.y, end.y) else maxi(3, ceili((end.x - start.x) / 0.42))
	for i in range(1, n + 1):
		var t := float(i) / n
		points.append(Vector2(lerpf(start.x, end.x, t), lerpf(start.y, end.y, 0.5 * (1.0 - cos(PI * t)))))

func _deck(points: Array[Vector2], x: float, half_width: float, tint: Color, dock_bay := false) -> void:
	var st := _surface()
	var trim := _surface()
	var fascia_faces := PackedVector3Array()
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		_quad(st, Vector3(x - half_width, a.y, a.x), Vector3(x + half_width, a.y, a.x),
			Vector3(x + half_width, b.y, b.x), Vector3(x - half_width, b.y, b.x), Color.WHITE)
		for side: float in [-1.0, 1.0]:
			var edge := x + side * half_width
			var center := edge - side * 0.18
			_quad(trim, Vector3(center - 0.15, a.y + 0.023, a.x), Vector3(center + 0.15, a.y + 0.023, a.x),
				Vector3(center + 0.15, b.y + 0.023, b.x), Vector3(center - 0.15, b.y + 0.023, b.x), tint)
			if a.y > 0.01 or b.y > 0.01:
				var low_a := Vector3(edge, 0.0, a.x)
				var high_a := Vector3(edge, a.y, a.x)
				var high_b := Vector3(edge, b.y, b.x)
				var low_b := Vector3(edge, 0.0, b.x)
				if dock_bay:
					# Integral loading plinth finish. All trim triangle positions
					# and shell collision stay the same, without overlay geometry.
					for v: Vector3 in [low_a, high_a, high_b, low_a, high_b, low_b]:
						trim.set_color(Color("608980") if v.y > 0.08 else Color("354a55"))
						trim.set_normal(Vector3(side, 0.0, 0.0))
						trim.set_uv(Vector2(v.z, v.y) / 4.0)
						trim.add_vertex(v)
				else:
					_quad(trim, low_a, high_a, high_b, low_b, STEEL)
				# Same faces as the visible fascia, excluding decorative paint.
				if a.y > 0.0:
					fascia_faces.append_array([low_a, high_a, high_b])
				if b.y > 0.0:
					fascia_faces.append_array([low_a, high_b, low_b])
	var mesh := st.commit()
	_render(mesh, Vector3.ZERO, CONCRETE)
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	_collider(Vector3.ZERO, shape)
	if not fascia_faces.is_empty():
		var fascia := ConcavePolygonShape3D.new()
		fascia.backface_collision = true
		fascia.set_faces(fascia_faces)
		_collider(Vector3.ZERO, fascia)
	var material := _material(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_render(trim.commit(), Vector3.ZERO, material)

func _add_paint() -> void:
	var st := _surface()
	var dash_spacing := LOOP_LENGTH / 86.0
	for i in range(86):
		var s := float(i) * dash_spacing
		_mark(st, loop_point(s), loop_point(s + 1.55), QUAY_PAINT, 0.16)
		# Arrowheads occupy existing paint gaps, so there is no coplanar overlap.
		if i % 9 == 3:
			var center := loop_point(s + 2.28)
			var forward := (loop_point(s + 2.48) - loop_point(s + 2.08)).normalized()
			_chevron(st, center, forward, QUAY_PAINT, 0.40, 0.72)
	# A distinct wider centre corridor is the flat way around both stunt lines.
	# Paired edges remain legible without requiring color discrimination.
	for z in range(-35, 42, 7):
		for x: float in [-0.72, 0.72]:
			_mark(st, Vector3(x, 0, z), Vector3(x, 0, z + 2), BYPASS_PAINT, 0.13)
		_chevron(st, Vector3(0, 0, z + 4), Vector3.BACK, BYPASS_PAINT, 0.65, 0.56)
	for x: float in [DOCK_X, SIGNAL_X]:
		for z: float in [33.0, 38.0, 43.0]:
			_mark(st, Vector3(x, 0, z), Vector3(x, 0, z + 1.75), AQUA if x < 0 else GOLD, 0.45)
	for z: float in [-32.25, -31.5]:
		_mark(st, Vector3(17, 0, z - 0.14), Vector3(17, 0, z + 0.14), GOLD, 0.85)
	# Two edge wells lead to the small pallet bank. Keep the center skater
	# silhouette clear; edge marks don't intersect each other or old paint.
	for side: float in [-1.0, 1.0]:
		for z: float in [-35.2, -32.2, -29.2]:
			var edge_x := DOCK_X + side * 2.68
			_mark(st, Vector3(edge_x, 0, z), Vector3(edge_x, 0, z + 1.20), DOCK_BAY_PAINT, 0.12)
		for i in range(3):
			var x := DOCK_X + side * (2.00 + .36 * float(i))
			_mark(st, Vector3(x,0,-26.8), Vector3(x + side * .19,0,-25.72), DOCK_BAY_ENTRY, 0.10)
	# Tease the service line on the open apron, not on the textured bank.
	_mark(st, Vector3(32.5,0,26.2), Vector3(32.5,0,25.2), Color("c47e51"), 0.16)
	_chevron(st, Vector3(32.5,0,23.7), Vector3.FORWARD, Color("c47e51"), 0.62, 0.54)
	var mat := _material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var paint := _render(st.commit(), Vector3.ZERO, mat)
	paint.name = "DocksWayfindingPaint"

func _chevron(st: SurfaceTool, center: Vector3, forward: Vector3, tint: Color, length: float, wing: float) -> void:
	var sides := forward.cross(Vector3.UP) * wing
	var tip := center + forward * length
	var tail := center - forward * length
	_mark(st, tail + sides, tip, tint, 0.12)
	_mark(st, tail - sides, tip, tint, 0.12)

func _mark(st: SurfaceTool, a: Vector3, b: Vector3, tint: Color, half_width: float) -> void:
	var wing := (b - a).normalized().cross(Vector3.UP) * half_width
	a.y = 0.025
	b.y = 0.025
	_quad(st, a + wing, a - wing, b - wing, b + wing, tint)

func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var n := (d - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_color(tint)
		st.set_normal(n)
		st.set_uv(Vector2(v.x, v.z) / 4.0)
		st.add_vertex(v)

func _material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func set_line_signs(index: int) -> void:
	# The elevated neighboring sign is unusually large in the low rail
	# camera; keep it as a landmark everywhere except that close approach.
	if is_instance_valid(_crane_sign):
		_crane_sign.visible = index != 3

func _sign(caption: String, pos: Vector3, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 90
	label.pixel_size = 0.012
	label.outline_size = 4
	label.outline_modulate = Color("172537")
	label.modulate = tint
	label.position = pos
	label.rotation.y = PI
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)
	return label

func _solid(pos: Vector3, size: Vector3, mat: Material) -> void:
	_box(pos, size, mat)
	_box_collider(pos, size)

func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	_render(box, pos, mat)

func _render(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _box_collider(pos: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_collider(pos, shape)

func _collider(pos: Vector3, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	var node := CollisionShape3D.new()
	node.shape = shape
	body.position = pos
	body.add_child(node)
	add_child(body)
