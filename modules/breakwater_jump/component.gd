extends Node3D
## Importable original timber kicker/catch. Origin y=0 is the level pad datum.
const LAUNCH: PackedScene = preload("launch_kicker/collision.glb")
const LANDING: PackedScene = preload("mega_landing/collision.glb")
const LAUNCH_VISUAL: PackedScene = preload("launch_kicker/visual.glb")
const LANDING_VISUAL: PackedScene = preload("mega_landing/visual.glb")
const LIFT := 0.42
const OFFSET := 23.4

func _ready() -> void:
	_ramp(LAUNCH_VISUAL, LAUNCH, Transform3D.IDENTITY, "Launch")
	_ramp(LANDING_VISUAL, LANDING, Transform3D(Basis.from_scale(Vector3(1,LIFT,1)),Vector3(OFFSET,0,0)), "Catch")
	# Visible blocking face for short jumps. It is below and just behind the
	# leading collision vertex, not an invisible gameplay-catching shelf.
	_box(Vector3(0.14, 1.86, 12.0), Vector3(11.1519, 0.93, 0), Color("#403328"), "CatchFront")
	_box(Vector3(0.14, 1.70, 5.0), Vector3(4.2757, 0.85, 0), Color("#403328"), "LaunchRear")

func _ramp(visual: PackedScene, collision: PackedScene, local: Transform3D, label: String) -> void:
	var art := visual.instantiate() as Node3D
	art.name = label + "Visual"
	art.transform = local
	add_child(art)
	var src := collision.instantiate() as Node3D
	var body := StaticBody3D.new()
	body.name = label + "Ride"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_bake_nodes(src, local, body)
	src.free()

func _bake_nodes(node: Node, incoming: Transform3D, out: StaticBody3D) -> void:
	var composite := incoming
	if node is Node3D:
		composite = incoming * node.transform
	if node is MeshInstance3D and node.mesh:
		var faces: PackedVector3Array = node.mesh.get_faces()
		for i in range(faces.size()):
			faces[i] = composite * faces[i]
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		var node_shape := CollisionShape3D.new()
		node_shape.shape = shape
		out.add_child(node_shape)
	for child in node.get_children():
		_bake_nodes(child, composite, out)

func _box(size: Vector3, center: Vector3, color: Color, label: String) -> void:
	var box := StaticBody3D.new()
	box.name = label
	box.position = center
	box.collision_mask = 0
	add_child(box)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	box.add_child(c)
	var vis := MeshInstance3D.new()
	var m := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material = mat
	m.size = size
	vis.mesh = m
	box.add_child(vis)
