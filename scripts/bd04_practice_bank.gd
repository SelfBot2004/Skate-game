extends Node3D
## The preview annex uses the original kit's ride mesh, not its render mesh.
const VISUAL := "res://art/bd04/practice/visual.glb"
const COLLISION := "res://art/bd04/practice/collision.glb"
const YARD := Vector3(-13.5, 0.008, -24.0)
const DECK_HEIGHT := 2.4263255
const HALF_JOIN := 0.30
const BANK_DECK_EDGE := 8.106373
const SPAWN_NAMES := ["Yard approach", "Bank deck"]
const WEST := -1.0
const TRAINING_MESH_LAYER := 1
var concrete: StandardMaterial3D

func build() -> bool:
	var art := load(VISUAL) as PackedScene
	var hit := load(COLLISION) as PackedScene
	if art == null or hit == null:
		return false
	position = YARD
	concrete = StandardMaterial3D.new()
	concrete.albedo_texture = load("res://art/bd04/practice/concrete_albedo.webp") as Texture2D
	concrete.normal_enabled = true
	concrete.normal_texture = load("res://art/bd04/practice/concrete_normal.webp") as Texture2D
	concrete.normal_scale = 0.28
	concrete.uv1_triplanar = true
	concrete.uv1_world_triplanar = true
	concrete.uv1_scale = Vector3(0.47, 0.47, 0.47)
	concrete.roughness = 0.91
	for side: float in [WEST, 1.0]:
		var bank := Node3D.new()
		bank.name = "WestBank" if side < 0.0 else "EastBank"
		add_child(bank)
		bank.position.x = side * (BANK_DECK_EDGE + HALF_JOIN)
		bank.rotation.y = 0.0 if side < 0.0 else PI
		var preview := art.instantiate()
		bank.add_child(preview)
		_apply_concrete(preview)
		var carrier := hit.instantiate() as Node3D
		bank.add_child(carrier)
		var body := StaticBody3D.new()
		body.name = "AuthoredRideSurface"
		body.collision_layer = TRAINING_MESH_LAYER
		body.collision_mask = 0
		bank.add_child(body)
		var count := _copy_collision(carrier, body)
		carrier.free()
		if count == 0:
			return false
	_add_bridge()
	return true

func _apply_concrete(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for slot in range(node.mesh.get_surface_count()):
			var authored: Material = node.mesh.surface_get_material(slot)
			if authored != null and authored.resource_name.begins_with("RampConcrete"):
				node.set_surface_override_material(slot, concrete)
	for child in node.get_children():
		_apply_concrete(child)

func _copy_collision(branch: Node, body: StaticBody3D) -> int:
	var count := 0
	if branch is MeshInstance3D:
		var source := branch as MeshInstance3D
		if source.mesh != null:
			var shape := source.mesh.create_trimesh_shape()
			if shape != null:
				var local_transform := body.global_transform.affine_inverse() * source.global_transform
				var hit := CollisionShape3D.new()
				hit.shape = shape
				hit.transform = local_transform
				body.add_child(hit)
				count += 1
	for child in branch.get_children():
		count += _copy_collision(child, body)
	return count

func _add_bridge() -> void:
	var deck := StaticBody3D.new()
	deck.name = "DeckConnector"
	deck.collision_layer = TRAINING_MESH_LAYER
	deck.collision_mask = 0
	add_child(deck)
	deck.position.y = DECK_HEIGHT - 0.12
	var size := Vector3(HALF_JOIN * 2.0 + 0.006, 0.24, 7.0)
	var box := BoxShape3D.new()
	box.size = size
	var col := CollisionShape3D.new()
	col.shape = box
	deck.add_child(col)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = concrete
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	deck.add_child(visual)
	# Side markers outside the ride envelope, rather than hard rails across it.
	for z: float in [-3.27, 3.27]:
		var strip := MeshInstance3D.new()
		var paint := BoxMesh.new()
		paint.size = Vector3(HALF_JOIN * 2.0, 0.008, 0.065)
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("d2a850")
		paint.material = ink
		strip.mesh = paint
		strip.position = Vector3(0.0, 0.122, z)
		deck.add_child(strip)

func spawn_point(index: int) -> Vector3:
	if index == 1:
		return to_global(Vector3(0.0, DECK_HEIGHT + 0.37, 0.0))
	return to_global(Vector3(-11.1, 0.37, 0.0))
