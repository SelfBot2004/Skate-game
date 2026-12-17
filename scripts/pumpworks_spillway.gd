extends Node3D
## Pumpworks Spillway: a former filter yard, not a scaled-up skate bowl.

const LANE_NAMES := ["Spillway Transfer", "Service Bank"]
const MAIN_X := -8.0
const BYPASS_X := 15.0
const CREST_Z := 18.0
const CATCH_MIN_Z := 27.0
const CATCH_MAX_Z := 63.0
const APRON_START_Z := 69.0
const HALF_W := 44.0
const REAR_Z := -86.0
const FRONT_Z := 144.0
const GROUND := preload("res://art/materials/park_ground.tres")
const CONCRETE := preload("res://art/materials/ramp_concrete.tres")
const ORANGE := Color("efac62")
const TEAL := Color("8bd3cf")
const IRON := Color("42586b")
var built := false
# Fixed-size, lazy geometry only; no live nodes, bodies, or dynamic combos.
enum BaseDeck { TRANSFER, CATCH, SERVICE }
static var _base_decks: Dictionary = {}
var _permanent_fascia_faces := PackedVector3Array()

func spawn_point(index: int) -> Vector3:
	return to_global(Vector3(MAIN_X if index <= 0 else BYPASS_X, 18.37, -68.0))

func spawn_heading(_index: int) -> Vector3:
	return (global_basis * Vector3.BACK).normalized()

func contains_world(p: Vector3) -> bool:
	if not p.is_finite():
		return false
	var local := to_local(p)
	return absf(local.x) < HALF_W and local.z > REAR_Z and local.z < FRONT_Z and local.y > -5.0 and local.y < 42.0

func build() -> void:
	if built:
		return
	built = true
	var floor := GROUND.duplicate() as StandardMaterial3D
	floor.uv1_scale = Vector3(HALF_W * 0.5, (FRONT_Z - REAR_Z) / 6.0, 1.0)
	floor.albedo_color = Color("c6c6d6")
	var center := (REAR_Z + FRONT_Z) * 0.5
	var span := FRONT_Z - REAR_Z
	var slab := Vector3(HALF_W * 2.0, 1.0, span)
	_box(Vector3(0, -0.525, center), slab, floor)
	_box_collider(Vector3(0, -0.5, center), slab)
	var steel := _material(IRON)
	var cream := _material(Color("9d8e78"))
	var orange := _material(ORANGE)
	for x: float in [-42.8, 42.8]:
		_solid(Vector3(x, 0.43, center), Vector3(0.65, 0.86, span - 1.4), steel)
	for z: float in [REAR_Z + 1.2, FRONT_Z - 1.2]:
		_solid(Vector3(0, 0.43, z), Vector3(HALF_W * 2.0 - 1.4, 0.86, 0.65), steel)
	# Landmark pump machinery is outside every start, runout and return corridor.
	_solid(Vector3(-35.8, 4.4, 43.0), Vector3(10.5, 8.8, 39.0), cream)
	_box(Vector3(-35.8, 8.9, 43.0), Vector3(11.5, 0.42, 40.0), steel)
	preload("res://scripts/pumpworks_roof_plant.gd").install(self)
	# Elevated pipe bridge crosses high over the two downhill routes. It carries no collision.
	for x: float in [-34.0, 34.0]:
		_solid(Vector3(x, 9.4, -36.0), Vector3(0.75, 18.8, 0.75), steel)
	for z: float in [-37.2, -35.4]:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.54
		pipe.bottom_radius = 0.54
		pipe.height = 68.0
		pipe.radial_segments = 10
		pipe.rings = 0
		var beam := _mesh(pipe, Vector3(0, 18.7, z), orange)
		beam.rotation.z = PI * 0.5
		_box(Vector3(0, 18.2, z), Vector3(68.0, 0.2, 0.66), steel)
	_build_lines()
	_add_paint()
	# West of the catch width and clear of dry runout, service bank and return.
	var marker_turn := Basis(Vector3.UP, PI * 0.5)
	var marker_stations: Array[Transform3D] = [
		Transform3D(marker_turn,Vector3(-16.8,0,29)),
		Transform3D(marker_turn,Vector3(-16.8,0,44)),
		Transform3D(marker_turn,Vector3(-16.8,0,60))]
	preload("res://scripts/industrial_gauge_kit.gd").build(self, marker_stations, [ORANGE, TEAL, Color("a6b39d")])
	# Keep the nearby label above the projected pipe bridge from the
	# default approach. Softer glyph edges prevent black cutout speckles.
	_sign("SPILLWAY", Vector3(-17.4, 20.7, -52.0), ORANGE, true)
	_sign("SERVICE BANK - NO JUMP", Vector3(22.2, 19.7, -52.0), TEAL)
	_sign("RETURN LOOP  <---", Vector3(21.8, 2.2, 97.0), TEAL)

func _build_lines() -> void:
	var transfer: Array[Vector2] = [Vector2(-77, 18)]
	for p: Vector2 in [Vector2(-58, 18), Vector2(-9, 0), Vector2(2, 0)]:
		_segment(transfer, p)
	for i in range(1, 41):
		var t := float(i) / 40.0
		transfer.append(Vector2(2.0 + 16.0 * t, 3.2 * t * t))
	_deck(transfer, MAIN_X, 7.2, ORANGE, BaseDeck.TRANSFER)
	var catch: Array[Vector2] = [Vector2(CATCH_MIN_Z, 0)]
	for p: Vector2 in [Vector2(34, 3.8), Vector2(39, 3.8), Vector2(CATCH_MAX_Z, 0)]:
		_segment(catch, p)
	_deck(catch, MAIN_X, 10.1, ORANGE, BaseDeck.CATCH)
	# Ground-level fallback through the dry basin; the parallel service bank is the
	# no-jump teaching line from the same altitude and is wide enough to return on.
	var service: Array[Vector2] = [Vector2(-77, 18)]
	_segment(service, Vector2(-58, 18))
	_segment(service, Vector2(11, 0))
	_deck(service, BYPASS_X, 6.1, TEAL, BaseDeck.SERVICE)
	if not _permanent_fascia_faces.is_empty():
		var walls := ConcavePolygonShape3D.new()
		walls.backface_collision = true
		walls.set_faces(_permanent_fascia_faces)
		_collider(Vector3.ZERO, walls)
		_permanent_fascia_faces.clear()

func add_combo_bank() -> void:
	if has_meta(&"combo_bank_installed"):
		return
	set_meta(&"combo_bank_installed", true)
	# Apron crossover bank: separate from the fixed transfer's straight runout.
	var crossover: Array[Vector2] = [Vector2(92.0, 0.0)]
	_segment(crossover, Vector2(98.0, 0.85))
	_segment(crossover, Vector2(101.0, 0.85))
	_segment(crossover, Vector2(112.0, 0.0))
	_deck(crossover, 11.0, 10.0, TEAL)

func install_apron_preview() -> void:
	if has_meta(&"apron_preview_installed"):
		return
	set_meta(&"apron_preview_installed", true)
	# Reuse the already-ridden maintenance crossover; this adds no second obstacle body.
	add_combo_bank()
	var paint := _surface()
	# Teal wayfinding splits after both steep lines, then leads around the crossover.
	_arrow(paint, Vector3(1.5, 0.041, 81.0), Vector3(0.69, 0.0, 0.72).normalized(), TEAL)
	_arrow(paint, Vector3(9.5, 0.041, 89.0), Vector3.BACK, TEAL)
	_arrow(paint, Vector3(16.8, 0.041, 117.0), Vector3.RIGHT, TEAL)
	_arrow(paint, Vector3(33.0, 0.041, 121.0), Vector3(0.58, 0.0, -0.81).normalized(), TEAL)
	_mesh(paint.commit(), Vector3.ZERO, _strip_material())

func _segment(points: Array[Vector2], next: Vector2) -> void:
	var start: Vector2 = points.back()
	var n := 1 if is_equal_approx(start.y, next.y) else maxi(6, ceili((next.x - start.x) / 0.39))
	for i in range(1, n + 1):
		var t := float(i) / n
		points.append(Vector2(lerpf(start.x, next.x, t), lerpf(start.y, next.y, (1.0 - cos(PI * t)) * 0.5)))

func _deck(points: Array[Vector2], x: float, h: float, stripe: Color, base_id := -1) -> void:
	if base_id >= 0 and _base_decks.has(base_id):
		_mount_deck(_base_decks[base_id])
		return
	var surf := _surface()
	var trim := _surface()
	var fascia := PackedVector3Array()
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		_strip(surf,x-h,x+h,a,b,0.0,Color.WHITE)
		_strip(trim,x-h+0.04,x-h+0.29,a,b,0.018,stripe)
		_strip(trim,x+h-0.29,x+h-0.04,a,b,0.018,stripe)
		if a.y > 0.005 or b.y > 0.005:
			for edge: float in [x-h,x+h]:
				var low_a := Vector3(edge, 0, a.x)
				var high_a := Vector3(edge, a.y, a.x)
				var high_b := Vector3(edge, b.y, b.x)
				var low_b := Vector3(edge, 0, b.x)
				_quad(trim, low_a, high_a, high_b, low_b, IRON)
				# These visible permanent walls are not paint or benchmark
				# decoration. Use the same hard edges as the authored fascia.
				if base_id >= 0:
					if a.y > 0.0:
						fascia.append_array([low_a, high_a, high_b])
					if b.y > 0.0:
						fascia.append_array([low_a, high_b, low_b])
	var solid := surf.commit()
	var collision := solid.create_trimesh_shape()
	collision.backface_collision = true
	var geometry := [solid, collision, trim.commit(), fascia]
	if base_id >= 0:
		_base_decks[base_id] = geometry
	_mount_deck(geometry)

func _mount_deck(geometry: Array) -> void:
	_mesh(geometry[0], Vector3.ZERO, CONCRETE)
	_collider(Vector3.ZERO, geometry[1])
	_mesh(geometry[2], Vector3.ZERO, _strip_material())
	_permanent_fascia_faces.append_array(geometry[3])

func _add_paint() -> void:
	var paint := _surface()
	# Dry filter bed (gap). Paint distinguishes landing table from ground-level bypass.
	var bed_start := 19.0
	var bed_tint := Color("536774")
	var grille_tint := Color("89a2ab")
	for i in range(4):
		var z := 20.0 + float(i) * 2.0
		_strip(paint, -15.3, -0.7, Vector2(bed_start, 0), Vector2(z, 0), 0.026, bed_tint)
		_strip(paint, -15.3, -0.7, Vector2(z, 0), Vector2(z + 0.22, 0), 0.026, grille_tint)
		bed_start = z + 0.22
	_strip(paint, -15.3, -0.7, Vector2(bed_start, 0), Vector2(26.8, 0), 0.026, bed_tint)
	for x: float in [MAIN_X, BYPASS_X, 30.0]:
		for z in range(70, 126, 8):
			_strip(paint,x-0.19,x+0.19,Vector2(z,0),Vector2(z+2.5,0),0.025,ORANGE if x == MAIN_X else TEAL)
	# Grounded return lane opposite the building; links back to Service Bank foot.
	for z in range(-61, 67, 8):
		_strip(paint,29.8,30.2,Vector2(z,0),Vector2(z+2.5,0),0.025,TEAL)
	# Entry cue and turn are painted into the existing mesh; no extra colliders.
	# At z=84 the rider is past both lines and can turn before the boundary.
	for x: float in [MAIN_X, 5.0, 18.0]:
		_arrow(paint, Vector3(x, 0.034, 84.0), Vector3.RIGHT, TEAL)
	for z: float in [97.0, 36.0, -14.0]:
		_arrow(paint, Vector3(30.0, 0.034, z), Vector3.FORWARD, TEAL)
	_mesh(paint.commit(), Vector3.ZERO, _strip_material())

func _arrow(st: SurfaceTool, tip: Vector3, direction: Vector3, color: Color) -> void:
	var side := Vector3(-direction.z, 0.0, direction.x)
	var neck := tip - direction * 1.2
	var tail := tip - direction * 2.7
	_quad(st, tail-side*0.16, tail+side*0.16, neck+side*0.16, neck-side*0.16, color)
	for vertex: Vector3 in [neck-side*0.63, neck+side*0.63, tip]:
		st.set_normal(Vector3.UP)
		st.set_color(color)
		st.set_uv(Vector2(vertex.x, vertex.z) / 4.0)
		st.add_vertex(vertex)


func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _strip(st: SurfaceTool, l: float, r: float, a: Vector2, b: Vector2, offset: float, color: Color) -> void:
	_quad(st,Vector3(l,a.y+offset,a.x),Vector3(r,a.y+offset,a.x),Vector3(r,b.y+offset,b.x),Vector3(l,b.y+offset,b.x),color)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var n := (d - a).cross(b - a).normalized()
	for v: Vector3 in [a,b,c,a,c,d]:
		st.set_color(color)
		st.set_normal(n)
		st.set_uv(Vector2(v.x,v.z) / 4.0)
		st.add_vertex(v)

func _material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.88
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func _strip_material() -> StandardMaterial3D:
	var mat := _material(Color.WHITE)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	return mat

func _sign(caption: String, pos: Vector3, tint: Color, soft_edges := false) -> void:
	var text := Label3D.new()
	text.text = caption
	text.font_size = 58
	text.pixel_size = 0.008
	text.outline_size = 3 if soft_edges else 9
	text.modulate = tint
	text.position = pos
	text.rotation.y = PI
	text.double_sided = false
	text.alpha_cut = Label3D.ALPHA_CUT_DISABLED if soft_edges else Label3D.ALPHA_CUT_DISCARD
	add_child(text)

func _mesh(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance

func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	_mesh(box,pos,mat)

func _solid(pos: Vector3, size: Vector3, mat: Material) -> void:
	_box(pos,size,mat)
	_box_collider(pos,size)

func _box_collider(pos: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_collider(pos,shape)

func _collider(pos: Vector3, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	var node := CollisionShape3D.new()
	node.shape = shape
	body.position = pos
	body.add_child(node)
	add_child(body)
