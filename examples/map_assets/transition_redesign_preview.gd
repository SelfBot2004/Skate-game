extends Node3D
## Isolated blockout of proposed zones; deliberately not the legacy map.
func _ready() -> void:
	var id := "summit_park"
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--map=metro_park":
			id = "metro_park"
	var extent := Vector2(220,240) if id == "summit_park" else Vector2(180,200)
	var ground := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(extent.x,0.5,extent.y)
	ground.mesh = mesh
	ground.position.y = -0.25
	ground.material_override = preload("res://art/materials/park_ground.tres")
	add_child(ground)
	# Ground is a visual guide only: avoid masking candidate surfaces.
	var additions := preload("res://scripts/transition_redesign.gd").new()
	add_child(additions)
	if not additions.build_map(id):
		push_error("Transition blockout failed")
	var eye := $Overview as Camera3D
	eye.position = Vector3(115,145,155)
	eye.look_at(Vector3(0,0,0))
