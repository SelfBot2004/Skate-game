extends RefCounted
## Render-only surface. Plan geometry and gameplay colliders are unchanged.
static func asphalt(centre_a: Vector2, centre_b: Vector2) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://examples/breakwater_r74/streets/e01_asphalt.gdshader")
	material.set_shader_parameter("asphalt_albedo", preload("res://art/bd04/asphalt033/surface_4k.webp"))
	material.set_shader_parameter("asphalt_detail", preload("res://art/bd04/asphalt033/normal_roughness_4k.webp"))
	material.set_shader_parameter("repair_a", Vector4(centre_a.x, centre_a.y, 0.94, 0.38))
	material.set_shader_parameter("repair_b", Vector4(centre_b.x, centre_b.y, 0.44, 0.46))
	return material

## Scanned concrete and visible saw-cut/kerb-bed seams. No new geometry or collision.
static func concrete(kind: int, bend_at: Vector3, direction_before: Vector2, direction_after: Vector2) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://examples/breakwater_r74/streets/e01_concrete_finish.gdshader")
	material.set_shader_parameter("concrete_albedo", preload("res://art/bd04/practice/concrete_albedo.webp"))
	material.set_shader_parameter("run_1", Vector4(direction_before.x, direction_before.y, -direction_before.y, direction_before.x))
	material.set_shader_parameter("run_2", Vector4(direction_after.x, direction_after.y, -direction_after.y, direction_after.x))
	material.set_shader_parameter("bend", bend_at)
	material.set_shader_parameter("surface_kind", float(kind))
	var tints: Array[Color] = [Color("bfc0b7"), Color("e2e0d7"), Color("c7c8bf")]
	material.set_shader_parameter("fill_tint", tints[kind])
	return material
