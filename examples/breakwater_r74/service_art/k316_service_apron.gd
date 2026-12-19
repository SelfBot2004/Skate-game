extends RefCounted
## K3-16 closed QA surface dressing. Existing geometry and physical material unchanged.
const FINISH := preload("res://examples/breakwater_r74/service_art/k316_apron_finish.gdshader")
const SCAN := preload("res://art/bd04/practice/concrete_albedo.webp")
const BOUNDS := Rect2(-237.0,184.0,3.45,24.0)

static func dress(formation: MeshInstance3D) -> bool:
	if formation == null:
		return false
	var prior := formation.material_override
	if prior is ShaderMaterial and prior.shader.resource_path == "res://examples/breakwater_r74/h07_art/h07_context_finish.gdshader":
		var combined := prior.duplicate() as ShaderMaterial
		combined.set_shader_parameter("show_k316_service_apron",true)
		combined.set_shader_parameter("k316_concrete",SCAN)
		formation.material_override = combined
		return true
	if not prior is StandardMaterial3D:
		return false
	var base := formation.material_override as StandardMaterial3D
	var polished := ShaderMaterial.new()
	polished.shader = FINISH
	polished.set_shader_parameter("terrain_color",base.albedo_color)
	polished.set_shader_parameter("terrain_roughness",base.roughness)
	polished.set_shader_parameter("k316_concrete",SCAN)
	formation.material_override = polished
	return true
