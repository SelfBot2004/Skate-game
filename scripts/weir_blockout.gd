extends Node3D
## Optional technical park; the west side is reserved for a straight rail line.
const RAIL_X := -11.45
const RAIL_SPAWN := Vector3(RAIL_X, 0.45, -16.0)
const RAIL_POP_Z := -10.5
var _rail: StaticBody3D
const SPAWN := Vector3(-9.0, 0.45, -14.0)
const CIRCUIT := [Vector3(-9,0,14), Vector3(9,0,16), Vector3(9,0,-14), Vector3(-9,0,-16)]
const DISH_ROUTE := [Vector3(0,0,-9), Vector3(0,0,0), Vector3(0,0,13), Vector3(8,0,16)]
const BYPASS := [Vector3(6,0,-9), Vector3(6,0,13), Vector3(8,0,16)]
const X := [-14.,-6.,-3.5,3.5,6.,14.]
const Z := [-21.,-13.,-10.,-6.,-2.,3.,7.,11.,15.,21.]
const Y := [0.,0.,0.25,0.25,-0.85,-0.85,-0.25,0.,0.,0.]

func _ready() -> void:
	add_child(preload("res://scripts/weir_control_house.gd").new())
	add_child(preload("res://scripts/weir_spectator_shelter.gd").new())
	add_child(preload("res://scripts/weir_flood_spine.gd").new())
	var faces := PackedVector3Array()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(Z.size()-1):
		for i in range(X.size()-1):
			var a := _vertex(i,j)
			var b := _vertex(i+1,j)
			var c := _vertex(i,j+1)
			var d := _vertex(i+1,j+1)
			var bank := i >= 1 and i <= 3 and j >= 1 and j <= 7
			var color := Color("547880") if bank else Color("69706f")
			for v: Vector3 in [a,b,c,b,d,c]:
				faces.append(v)
				surface.set_color(color)
				surface.add_vertex(v)
	surface.generate_normals()
	var deck := MeshInstance3D.new()
	deck.name = "ContinuousConcrete"
	deck.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.89
	deck.material_override = material
	add_child(deck)
	var collision := ConcavePolygonShape3D.new()
	collision.backface_collision = true
	collision.set_faces(faces)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = collision
	body.add_child(shape)
	add_child(body)
	# Solid, unbroken corners at the perimeter; ground remains unchanged.
	_box("FloodWall", Vector3(28,2.6,0.65), Vector3(0,1.0,-20.65), Color("495e5d"), true)
	_box("OutletWall", Vector3(28,2.1,0.65), Vector3(0,0.75,20.65), Color("4e6869"), true)
	# Trim only the meshes to butt against the end walls; keep sealed full-depth colliders.
	_box("WestGuard", Vector3(0.65,2.1,42), Vector3(-13.65,0.75,0), Color("566864"), true, 40.65)
	_box("EastGuard", Vector3(0.65,2.1,42), Vector3(13.65,0.75,0), Color("566864"), true, 40.65)
	_box("OutletInspectionStripe", Vector3(5.0,0.16,0.04), Vector3(6.0,1.47,20.31), Color("6fb3a5"))
	_box("FloodGauge", Vector3(0.27,1.55,0.04), Vector3(-7.4,1.12,-20.31), Color("c99957"))
	_add_viewing_steps()
	_box("TealOutletMarker", Vector3(0.20,1.75,1.2), Vector3(4.4,0.875,13), Color("358d87"))
	_box("AmberDishMarker", Vector3(1.0,1.50,0.20), Vector3(-4.8,0.75,-13), Color("bd853d"))

	_add_technical_rail()
	_add_outlet_sill()

func _add_outlet_sill() -> void:
	var span := [-2.9, -1.55, 1.55, 2.9]
	var heights := [-0.025, 0.28, 0.28, -0.025]
	var across := [-0.825, -0.645, -0.525, 0.645, 0.825]
	var tint := [Color("777366"), Color("5e8981"), Color("a39b87"), Color("777366")]
	var origin_local := Vector3(-6.7, 0.0, 17.7)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var faces := PackedVector3Array()
	for i in range(span.size() - 1):
		for j in range(across.size() - 1):
			var a := Vector3(span[i], -0.025 if j == 0 else heights[i], across[j])
			var b := Vector3(span[i+1], -0.025 if j == 0 else heights[i+1], across[j])
			var c := Vector3(span[i], -0.025 if j+1 == across.size()-1 else heights[i], across[j+1])
			var d := Vector3(span[i+1], -0.025 if j+1 == across.size()-1 else heights[i+1], across[j+1])
			for vertex: Vector3 in [a,b,c,b,d,c]:
				var point := origin_local + vertex.rotated(Vector3.UP, 0.12)
				faces.append(point)
				surface.set_color(tint[j])
				surface.add_vertex(point)
	surface.generate_normals()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "OutletMaintenanceSill"
	mesh_instance.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.88
	mesh_instance.material_override = material
	add_child(mesh_instance)
	var body := StaticBody3D.new()
	body.name = "OutletMaintenanceSillBody"
	var collision := ConcavePolygonShape3D.new()
	collision.backface_collision = true
	collision.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = collision
	body.add_child(shape)
	add_child(body)

func _add_viewing_steps() -> void:
	# A long low seat faces the whole Dish. The shorter upper tiers face the
	# pump-side approach; the softer outlet end stays open for people passing.
	# Keep the hard edges square to the floodworks, not randomly rotated.
	var lengths := [9.2, 6.8, 4.5]
	var centers := [0.8, -0.15, -0.65]
	var concrete := [Color("a39b8c"), Color("998f82"), Color("918a7d")]
	for i in 3:
		var rise := 0.45 * (i + 1)
		# Narrow expansion joints keep adjacent vertical faces from sharing a plane.
		_box("SpectatorTier%d" % i, Vector3(0.685, rise, lengths[i]),
			Vector3(11.3925 + i * 0.70, rise * 0.5, centers[i]), concrete[i], true)

func _add_technical_rail() -> void:
	var center := Vector3(RAIL_X, 0.505, -3.0)
	var size := Vector3(0.11, 0.11, 6.0)
	_box("WestTechnicalRail", size, center, Color("dbac56"))
	for z in [-5.6, -3.0, -0.4]:
		_box("WestRailPost", Vector3(0.1, 0.45, 0.11), Vector3(RAIL_X, 0.225, z), Color("33494a"))
	_box("WestPopStripe", Vector3(1.0, 0.012, 0.12), Vector3(RAIL_X, 0.008, RAIL_POP_Z), Color("f1c36c"))
	_rail = StaticBody3D.new()
	_rail.name = "WestTechnicalRailBody"
	_rail.position = center
	_rail.collision_layer = 16
	_rail.collision_mask = 0
	_rail.add_to_group("grind_rail")
	add_child(_rail)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	_rail.add_child(collider)

func grind_line_world() -> Dictionary:
	return {"start": to_global(Vector3(RAIL_X, 0.56, -6.0)), "end": to_global(Vector3(RAIL_X, 0.56, 0.0)), "body": _rail}

func _vertex(i: int,j: int) -> Vector3:
	return Vector3(X[i], Y[j] if i == 2 or i == 3 else 0.0, Z[j])

# Benchmark scenery uses the same diagonal (a,b,c and b,d,c) as mesh and collider.
func benchmark_surface_height(x: float, z: float, fallback: float) -> float:
	if x < X.front() or x > X.back() or z < Z.front() or z > Z.back():
		return fallback
	var i := 0
	var j := 0
	while i < X.size() - 2 and x > X[i+1]:
		i += 1
	while j < Z.size() - 2 and z > Z[j+1]:
		j += 1
	var u := inverse_lerp(X[i], X[i+1], x)
	var v := inverse_lerp(Z[j], Z[j+1], z)
	var a := _vertex(i,j).y
	var b := _vertex(i+1,j).y
	var c := _vertex(i,j+1).y
	var d := _vertex(i+1,j+1).y
	if u + v <= 1.0:
		return a + (b-a)*u + (c-a)*v
	return d + (c-d)*(1.0-u) + (b-d)*(1.0-v)

## Landmarks do not block normal riding; the rail uses the dedicated contact layer.
func _box(label: String, size: Vector3, pos: Vector3, color: Color, solid := false, visual_depth := -1.0) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	var cube := BoxMesh.new()
	cube.size = Vector3(size.x, size.y, visual_depth) if visual_depth > 0.0 else size
	instance.mesh = cube
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	instance.material_override = material
	instance.position = pos
	add_child(instance)
	if solid:
		var wall := StaticBody3D.new()
		wall.name = label + "Body"
		var hull := BoxShape3D.new()
		hull.size = size
		var collider := CollisionShape3D.new()
		collider.shape = hull
		wall.add_child(collider)
		wall.position = pos
		add_child(wall)
