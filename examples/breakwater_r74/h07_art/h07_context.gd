extends RefCounted
## Local X/Z rectangles on the east service flank of the closed H07 test site.
## The entire reserve + sightline ring remains undressed.
const FINISH := preload("res://examples/breakwater_r74/h07_art/h07_context_finish.gdshader")
const ASPHALT := preload("res://art/bd04/asphalt033/surface_4k.webp")
const SERVICE := Rect2(-1.25, -6.85, 8.25, 2.2)
const SPUR := Rect2(4.45, -7.55, 2.7, 1.15)
const COVER := Rect2(5.97, -7.16, .53, .39)

static func dress(site: Node3D, formation: MeshInstance3D) -> void:
	if formation == null or not formation.material_override is StandardMaterial3D:
		return
	var existing := formation.material_override as StandardMaterial3D
	var art := ShaderMaterial.new()
	art.shader = FINISH
	art.set_shader_parameter("stage_from_world", site.global_transform.affine_inverse())
	art.set_shader_parameter("formation", existing.albedo_color)
	art.set_shader_parameter("aggregate", ASPHALT)
	art.set_shader_parameter("service_rect", _as_uniform(SERVICE))
	art.set_shader_parameter("spur_rect", _as_uniform(SPUR))
	art.set_shader_parameter("cover_rect", _as_uniform(COVER))
	formation.material_override = art

static func _as_uniform(r: Rect2) -> Vector4:
	return Vector4(r.position.x, r.position.y, r.end.x, r.end.y)
