extends Node3D
var _finished := 0

func build(freight: Node3D) -> void:
	if _finished > 0 or not is_instance_valid(freight): return
	var kinds := {"bd04_baggage_island_mesh":0.0,"bd04_loading_platform_mesh":1.0,"bd04_crane_transfer_mesh":2.0,"bd04_crane_catch_mesh":3.0}
	for child in freight.get_children():
		if not child is MeshInstance3D or child.mesh is not ArrayMesh: continue
		var kind:=float(kinds.get(String(child.name),4.0))
		var material:=ShaderMaterial.new()
		material.shader=preload("res://art/bd04/bd04_work_surface.gdshader")
		material.set_shader_parameter("surface_grain",preload("res://art/bd04/bd04_pavement_detail.png"))
		material.set_shader_parameter("kind",kind)
		material.set_shader_parameter("centre",-11.5 if kind<1.5 else (7.5 if kind<3.5 else -3.5))
		material.set_shader_parameter("pour_offset",kind*.69+.24)
		child.material_override=material
		_finished+=1

func report()->Dictionary:
	return {"weathered_surfaces":_finished,"new_colliders":0}
