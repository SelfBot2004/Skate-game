class_name SkateRamp
extends Node3D

# All distances are metres. C1-continuous profile at the platform and runout.
const WIDTH: float = 15.0
var drop: float
var run: float
var kicker_length: float = 24.0
var kicker_height: float = 5.0

static func profile(h: float, length: float, z: float) -> float:
	var u := clampf(z / length, 0.0, 1.0)
	return h * (1.0 + cos(PI * u)) * 0.5

func build(height: float, length: float) -> void:
	drop = height
	run = length
	kicker_height = minf(5.0, drop * 0.25)
	kicker_length = clampf(drop * 0.8, 7.0, 24.0)
	var points: Array[Vector2] = [Vector2(-15.0, drop)]
	var segments := maxi(48, ceili(run / 0.75))
	for i in range(segments + 1):
		var z := run * float(i) / segments
		points.append(Vector2(z, profile(drop, run, z)))
	points.append(Vector2(run + 22.0, 0.0))
	for i in range(1, 33):
		var u := float(i) / 32.0
		points.append(Vector2(run + 22.0 + kicker_length * u, kicker_height * u * u))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var left_a := Vector3(-WIDTH / 2.0, a.y, a.x)
		var right_a := Vector3(WIDTH / 2.0, a.y, a.x)
		var left_b := Vector3(-WIDTH / 2.0, b.y, b.x)
		var right_b := Vector3(WIDTH / 2.0, b.y, b.x)
		for vertex in [left_a, right_a, left_b, right_a, right_b, left_b]:
			st.set_uv(Vector2(vertex.x / 4.0, vertex.z / 4.0))
			st.add_vertex(vertex)
	st.generate_normals()
	var mesh := st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("cba47d")
	material.roughness = 0.85
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	add_child(visual)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	# Lightweight supports: visual only, no unnecessary collisions.
	for z in range(0, int(run), 10):
		var y := profile(drop, run, float(z))
		if y < 1.0:
			continue
		for x in [-6.8, 6.8]:
			var column := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.65, y, 0.65)
			column.mesh = box
			column.position = Vector3(x, y * 0.5, z)
			var steel := StandardMaterial3D.new()
			steel.albedo_color = Color("47515c")
			column.material_override = steel
			add_child(column)
