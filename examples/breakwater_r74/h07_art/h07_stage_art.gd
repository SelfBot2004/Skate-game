extends RefCounted
## Render-only dressing on the existing T34 assembly. World physics and silhouettes are unchanged.
const FINISH := preload("res://examples/breakwater_r74/h07_art/h07_stage_finish.gdshader")
const CONCRETE := preload("res://art/bd04/practice/concrete_albedo.webp")

static func dress(site: Node3D, step_up: Node3D, pad_mesh: MeshInstance3D, feather_mesh: MeshInstance3D) -> void:
	var stage_from_world: Transform3D = site.global_transform.affine_inverse()
	var timber := material(0.0, stage_from_world)
	var metal_facing := material(1.0, stage_from_world)
	for surface_id: String in ["T34LaunchVisual", "T34LandingVisual"]:
		var visual := step_up.get_node_or_null(surface_id) as MeshInstance3D
		if visual != null:
			visual.material_override = timber
	for end_id: String in ["T34LaunchFace", "T34CatchFace"]:
		var body := step_up.get_node_or_null(end_id)
		if body == null:
			continue
		for child: Node in body.get_children():
			if child is MeshInstance3D:
				child.material_override = metal_facing
	if pad_mesh != null:
		pad_mesh.material_override = material(2.0, stage_from_world)
	if feather_mesh != null:
		feather_mesh.material_override = material(3.0, stage_from_world)

static func material(kind: float, stage_from_world: Transform3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	mat.set_shader_parameter("stage_from_world", stage_from_world)
	mat.set_shader_parameter("finish_kind", kind)
	mat.set_shader_parameter("scan_albedo", CONCRETE)
	mat.set_shader_parameter("formation", Color("#7b8b80"))
	return mat
