extends RefCounted
## Flush cast-concrete/brick/mulch context west of T12. No terrain or route changes.
const FINISH := preload("res://examples/breakwater_r74/garden_art/t12_west_garden.gdshader")
const CONCRETE := preload("res://art/bd04/practice/concrete_albedo.webp")
const BRICK := preload("res://art/bd04/harbour_brick_diffuse.jpg")
const BOUNDS := Rect2(-262.65,14.5,3.10,8.9)

static func dress(macro_surface: MeshInstance3D) -> bool:
	if macro_surface == null or not macro_surface.material_override is StandardMaterial3D:
		return false
	var original := macro_surface.material_override as StandardMaterial3D
	var finish := ShaderMaterial.new()
	finish.shader = FINISH
	finish.set_shader_parameter("concrete_scan",CONCRETE)
	finish.set_shader_parameter("brick_scan",BRICK)
	finish.set_shader_parameter("original_color",original.albedo_color)
	finish.set_shader_parameter("original_roughness",original.roughness)
	macro_surface.material_override = finish
	return true
