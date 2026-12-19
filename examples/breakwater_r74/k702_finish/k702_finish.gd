extends Node
## Render-only override, using the native mesh's chainage/lateral vertex UV2.
const FINISH := preload("res://examples/breakwater_r74/k702_finish/k702_concrete.gdshader")
const OLD := preload("res://examples/breakwater_r74/streets/e01_concrete_finish.gdshader")
var replaced: Array[String] = []

func _ready() -> void:
	var terrain := get_parent().get_node("R74Terrain")
	for region: String in ["Pavement", "SouthKerb", "NorthKerb"]:
		var name := "K702BasinPromenade" + region
		var view := terrain.get_node_or_null(name) as MeshInstance3D
		if view == null:
			continue
		var prior := view.material_override as ShaderMaterial
		if prior == null or prior.shader != OLD:
			continue
		var finish := ShaderMaterial.new()
		finish.shader = FINISH
		for uniform: String in ["concrete_albedo", "surface_kind", "fill_tint"]:
			finish.set_shader_parameter(uniform, prior.get_shader_parameter(uniform))
		view.material_override = finish
		replaced.append(name)
