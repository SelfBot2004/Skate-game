extends Node3D
## Optional manual practice pocket; no changes to Weir's old lanes/colliders.
const SPAWN := Vector3(3.7, 0.45, -18.5)
const HEADING := Vector3.RIGHT
const START_X := 9.65
const CENTER_Z := -18.5
const HALF_WIDTH := 1.45
const RADIUS := 3.35
const MAX_ANGLE := 1.2217304764 # 70°, inside the rider's 78° floor limit.
const BASE_LIFT := 0.018
const DIVISIONS := 28
const COPING_HEADING := Vector3.FORWARD
const RUNUP_SPAWN_Z := -11.8
const TAKEOFF_MARK_Z := -13.52
const RETURN_TOE_Z := -4.8
var _coping: StaticBody3D
var _riding_surface: StaticBody3D

static func coping_spawn() -> Vector3:
	var top := _point(DIVISIONS)
	return Vector3(top.x + 0.012, top.y + 0.35, RUNUP_SPAWN_Z)

func grind_line_world() -> Dictionary:
	var top := _point(DIVISIONS)
	var x := top.x + 0.012
	return {"start": to_global(Vector3(x, top.y + 0.047, CENTER_Z + HALF_WIDTH)),
		"end": to_global(Vector3(x, top.y + 0.047, CENTER_Z - HALF_WIDTH)),
		"body": _coping, "stall_surface": _riding_surface, "drop_axis": -global_transform.basis.x.normalized()}

func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "QuarterpipeRidingSurface"
	_riding_surface = body
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(DIVISIONS):
		var a := _point(i)
		var b := _point(i + 1)
		var left_a := Vector3(a.x, a.y, CENTER_Z - HALF_WIDTH)
		var right_a := Vector3(a.x, a.y, CENTER_Z + HALF_WIDTH)
		var left_b := Vector3(b.x, b.y, CENTER_Z - HALF_WIDTH)
		var right_b := Vector3(b.x, b.y, CENTER_Z + HALF_WIDTH)
		for v: Vector3 in [left_a, right_a, left_b, right_a, right_b, left_b]:
			surface.set_uv(Vector2(v.x, v.z) * 0.35)
			surface.add_vertex(v)
	surface.generate_normals()
	var mesh := surface.commit()
	var deck := MeshInstance3D.new()
	deck.mesh = mesh
	deck.material_override = preload("res://art/materials/ramp_concrete.tres")
	body.add_child(deck)
	var collision := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	_add_skirts()
	var top := _point(DIVISIONS)
	var tube := CylinderMesh.new()
	tube.height = HALF_WIDTH * 2.0
	tube.top_radius = 0.047
	tube.bottom_radius = 0.047
	tube.radial_segments = 12
	var trim := MeshInstance3D.new()
	trim.name = "LipTrim"
	trim.mesh = tube
	trim.position = Vector3(top.x + 0.012, top.y, CENTER_Z)
	trim.rotation.x = PI / 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("de9144")
	mat.roughness = 0.43
	trim.material_override = mat
	add_child(trim)
	_coping = StaticBody3D.new()
	_coping.name = "LipCopingContact"
	_coping.position = trim.position
	_coping.collision_layer = 16
	_coping.collision_mask = 0
	var coping_shape := CollisionShape3D.new()
	var bounds := CylinderShape3D.new()
	bounds.radius = 0.047
	bounds.height = HALF_WIDTH * 2.0
	coping_shape.rotation.x = PI / 2.0
	coping_shape.shape = bounds
	_coping.add_child(coping_shape)
	add_child(_coping)
	# Only the raised runup can feed this lengthwise line. The normal floor
	# spawn still rides across the lip, and fails the existing alignment gate.
	var runup_near := CENTER_Z + HALF_WIDTH
	var runup_far := -11.25
	_build_solid_box("CopingRunup", Vector3(1.02, 0.28, runup_far - runup_near),
		Vector3(top.x + 0.012, top.y - 0.14, (runup_far + runup_near) * 0.5), Color("596562"))
	_build_grounded_return(top)
	var cue := MeshInstance3D.new()
	cue.name = "CopingTakeoffCue"
	var cue_mesh := BoxMesh.new()
	cue_mesh.size = Vector3(0.88, 0.014, 0.25)
	cue.mesh = cue_mesh
	cue.position = Vector3(top.x + 0.012, top.y + 0.018, TAKEOFF_MARK_Z)
	cue.material_override = mat
	add_child(cue)
	# The narrow service deck and fence are strictly behind the riding arc.
	# Keep full-Push riders inside this quarter rather than clearing the old guard.
	_build_solid_box("ServiceDeck", Vector3(13.42 - top.x, 0.25, 2.0 * HALF_WIDTH),
		Vector3((13.42 + top.x) * 0.5, top.y - 0.125, CENTER_Z), Color("596562"))
	_build_solid_box("DeckBackstop", Vector3(0.18, 1.65, 2.0 * HALF_WIDTH),
		Vector3(13.39, top.y + 0.825, CENTER_Z), Color("3d5552"))

# A flush feeder at the run-up's back edge. It never crosses the old
# east circuit (x=9), and ends before the spectator steps at z=-4.
func _build_grounded_return(top: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One material and the existing surfaces: rendered joinery, not decals.
	var concrete: StandardMaterial3D = preload("res://art/materials/ramp_concrete.tres").duplicate()
	concrete.vertex_color_use_as_albedo = true
	var near_z := -11.25
	for i in range(20):
		var corners: Array[Vector3] = []
		for j in [i, i + 1]:
			var u := float(j) / 20.0
			var y := lerpf(top.y, -0.015, u * u * (3.0 - 2.0 * u))
			var z := lerpf(near_z, RETURN_TOE_Z, u)
			corners.append(Vector3(top.x + .012 - lerpf(.51, 2.28, u), y, z))
			corners.append(Vector3(top.x + .012 + .51, y, z))
		for index in [0, 1, 2, 1, 3, 2]:
			var v := corners[index]
			st.set_color(Color("eee9dc"))
			st.set_uv(Vector2(v.x, v.z) * .35)
			st.add_vertex(v)
		# Close the exposed sides without adding a plane along the floor.
		for edge in [0, 1]:
			var a := corners[edge]
			var b := corners[edge+2]
			var low_a := Vector3(a.x, -.075, a.z)
			var low_b := Vector3(b.x, -.075, b.z)
			var side := [a, low_a, b, b, low_a, low_b] if edge == 0 else [a, b, low_a, b, low_b, low_a]
			for vertex: Vector3 in side:
				# Integral panels frame the access ramp; warm top shoulders
				# guide the eye uphill while lower faces read as wet concrete.
				var panel_a := Color("9ab7b1") if (i / 4) % 2 == 0 else Color("88aba5")
				var panel_b := Color("6c8887") if edge == 0 else Color("627a79")
				st.set_color(panel_b if vertex.y < -.065 else panel_a)
				st.set_uv(Vector2(vertex.z, vertex.y) * .35)
				st.add_vertex(vertex)
	st.generate_normals()
	var shared := st.commit()
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = shared
	mesh_node.material_override = concrete
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.name = "CopingGroundedReturn"
	body.add_child(mesh_node)
	var collision := CollisionShape3D.new()
	var shape := shared.create_trimesh_shape()
	shape.backface_collision = true
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func set_turnout_enabled(enabled: bool) -> void:
	var turnout := get_node_or_null("WestCopingTurnout")
	if enabled and turnout == null:
		var top := _point(DIVISIONS)
		var inner_x := top.x + 0.012 - 0.51
		var outer_x := 10.25
		var near_z := -15.75
		var far_z := -11.26
		_build_solid_box("WestCopingTurnout", Vector3(inner_x - outer_x, 0.23, far_z - near_z),
			Vector3((inner_x + outer_x) * 0.5, top.y - 0.115, (near_z + far_z) * 0.5), Color("657570"))
	elif not enabled and turnout != null:
		remove_child(turnout)
		turnout.queue_free()

# Only caps the visual sides; the swept front remains the active riding collider.
func _add_skirts() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [CENTER_Z - HALF_WIDTH, CENTER_Z + HALF_WIDTH]:
		for i in range(DIVISIONS):
			var a := _point(i)
			var b := _point(i + 1)
			for v: Vector3 in [Vector3(a.x, 0.0, z), Vector3(b.x, 0.0, z), Vector3(a.x, a.y, z),
					Vector3(a.x, a.y, z), Vector3(b.x, 0.0, z), Vector3(b.x, b.y, z)]:
				surface.add_vertex(v)
	surface.generate_normals()
	var visual := MeshInstance3D.new()
	visual.name = "ConcreteSideCaps"
	visual.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("414e4c")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	visual.material_override = mat
	add_child(visual)

func _build_solid_box(label: String, size: Vector3, at: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	visual.material_override = material
	body.add_child(visual)
	var col := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	col.shape = bounds
	body.add_child(col)
	add_child(body)

static func _point(index: int) -> Vector2:
	var angle := MAX_ANGLE * float(index) / float(DIVISIONS)
	return Vector2(START_X + RADIUS * sin(angle), BASE_LIFT + RADIUS * (1.0 - cos(angle)))
