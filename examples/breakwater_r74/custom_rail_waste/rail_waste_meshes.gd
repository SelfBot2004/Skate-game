extends RefCounted
## Original SkateLab authoring geometry. Assemble indexed primitives into a
## single mesh per prop, at most one surface per material; no external assets.

static func add_part(surfaces: Dictionary, key: String, mesh: PrimitiveMesh,
		at: Vector3, basis := Basis.IDENTITY) -> void:
	if not surfaces.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[key] = st
	var tool: SurfaceTool = surfaces[key]
	tool.append_from(mesh, 0, Transform3D(basis, at))


static func box(surfaces: Dictionary, key: String, size: Vector3, at: Vector3,
		basis := Basis.IDENTITY) -> void:
	var part := BoxMesh.new()
	part.size = size
	add_part(surfaces, key, part, at, basis)


static func finish(parts: Dictionary, tones: Dictionary) -> ArrayMesh:
	var merged := ArrayMesh.new()
	for key: String in parts:
		var tool: SurfaceTool = parts[key]
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tones[key])
		material.roughness = .86
		if key == "galv":
			material.metallic = .38
		tool.set_material(material)
		tool.index()
		tool.commit(merged)
	return merged


static func sorting_cart(trim: String) -> ArrayMesh:
	var parts := {}
	var shell := CylinderMesh.new()
	shell.top_radius = .5
	shell.bottom_radius = .43
	shell.height = 1.0
	shell.radial_segments = 4
	shell.rings = 0
	# Turn four-sided ring into a square frustum, then map it to a wider shell.
	var shell_frame := Basis.from_scale(Vector3(1.86, .83, 1.27)) * Basis(Vector3.UP, PI/4.0)
	add_part(parts, "body", shell, Vector3(0, .65, 0), shell_frame)
	box(parts, "trim", Vector3(1.38,.12,1.02), Vector3(0,1.13,0))
	for i in range(9):
		box(parts, "trim", Vector3(.024,.025,.90), Vector3((i-4)*.139,1.20,0))
	box(parts, "dark", Vector3(.42,.04,.08), Vector3(0,1.236,-.43))
	box(parts, "galv", Vector3(1.29,.065,.752), Vector3(0,.203,0))
	for sign_x: float in [-1,1]:
		box(parts, "galv", Vector3(.052,.097,.777),Vector3(sign_x*.676,.76,0))
		for sign_z: float in [-1,1]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = .11
			wheel.bottom_radius = .11
			wheel.height = .068
			wheel.radial_segments = 10
			wheel.rings = 0
			add_part(parts, "dark", wheel, Vector3(sign_x*.61,.112,sign_z*.36), Basis(Vector3.FORWARD, PI/2.0))
	for i in range(3):
		box(parts, "trim", Vector3(.16,.13,.014), Vector3((i-1)*.2,.83,-.456))
	return finish(parts, {"body":"31393d", "trim":trim, "dark":"23282b", "galv":"8e9691"})


static func screen() -> ArrayMesh:
	var parts := {}
	for x: float in [-1.05, 1.05]:
		box(parts,"galv",Vector3(.105,1.80,.15),Vector3(x,.9,0))
		box(parts,"galv",Vector3(.15,.028,.21),Vector3(x,.014,0))
	for y: float in [.31,1.53]:
		box(parts,"galv",Vector3(2.04,.073,.085),Vector3(0,y,.04))
	for i in range(16):
		var x := (i-7.5)*.126
		box(parts,"slatA" if i%3 else "slatB",Vector3(.108,1.52,.044),Vector3(x,.925,-.034))
	return finish(parts, {"galv":"858d88", "slatA":"57615a", "slatB":"626c61"})
