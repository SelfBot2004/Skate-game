extends RefCounted
## Roof-mounted fan skid: original geometry, one opaque draw surface, no collider.

static func install(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := Color("43545f")
	var casing := Color("87968e")
	var shroud := Color("617570")
	var cap := Color("273a45")
	var ochre := Color("bc873e")
	for z: float in [32.0, 43.0, 54.0]:
		var at := Vector3(-35.8, 9.105, z)
		_add(st, BoxMesh.new(), at + Vector3(0, .22, 0), Vector3(4.5,.44,3.8), iron)
		_add(st, BoxMesh.new(), at + Vector3(0,.83,0), Vector3(3.6,.84,3.15), casing)
		_add(st, _drum(), at + Vector3(0,1.48,0), Vector3(2.92,.52,2.92), shroud)
		_add(st, _drum(), at + Vector3(0,1.75,0), Vector3(2.59,.14,2.59), cap)
		for i in range(-3,4):
			_add(st, BoxMesh.new(), at + Vector3(float(i)*.30,1.84,0), Vector3(.048,.047,2.22 - .11 * absf(float(i))), iron)
		_add(st, BoxMesh.new(), at + Vector3(1.91,.88,0), Vector3(.29,.54,1.0), ochre)
	st.index()
	var plant := MeshInstance3D.new()
	plant.name = "BatchedRooftopFanSkids"
	plant.mesh = st.commit()
	var surface := StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo = true
	surface.roughness = .84
	plant.material_override = surface
	plant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plant)
	_install_intake(parent, surface)

static func _install_intake(parent: Node3D, surface: StandardMaterial3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shroud := Color("617570")
	var cap := Color("273a45")
	var ochre := Color("bc873e")
	var casing := Color("87968e")
	for z: float in [29.0, 51.0]:
		_add(st, BoxMesh.new(), Vector3(-30.51, 3.3, z), Vector3(0.12, 5.4, 6.6), shroud)
	_add(st, BoxMesh.new(), Vector3(-30.51, 3.3, 40.0), Vector3(0.12, 5.4, 6.6), cap)
	for z: float in [37.05, 42.95]:
		_add(st, BoxMesh.new(), Vector3(-30.40, 3.3, z), Vector3(0.14, 5.16, 0.19), ochre)
	for i in range(7):
		_add(st, BoxMesh.new(), Vector3(-30.38, 1.36 + float(i) * 0.62, 40.0), Vector3(0.18, 0.18, 5.45), casing)
	st.index()
	var intake := MeshInstance3D.new()
	intake.name = "BatchedPumpHouseIntake"
	intake.mesh = st.commit()
	intake.material_override = surface
	intake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(intake)

static func _drum() -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = .5
	mesh.bottom_radius = .5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 0
	return mesh

static func _add(st: SurfaceTool, shape: PrimitiveMesh, p: Vector3, scale: Vector3, tint: Color) -> void:
	var arrays := shape.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		st.set_color(tint)
		st.set_normal((normals[index] / scale).normalized())
		st.add_vertex(vertices[index] * scale + p)
