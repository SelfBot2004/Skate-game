extends Node3D
## Existing native UV2.x is surveyed station in metres. No nodes or shapes are created.
const FINISH := preload("res://examples/breakwater_r74/e04_walk_finish/e04_walk_finish.gdshader")
const SPANS := {"E04Lower": Vector2(20.5,41.25), "E04Upper": Vector2(76.5,92.75)}
var installed: Array[String] = []

func _ready() -> void:
	if not get_parent().has_meta("automatic_finish") or get_parent().get_meta("automatic_finish"):
		apply.call_deferred()

func apply() -> bool:
	if not installed.is_empty(): return installed.size()==4
	var terrain := get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.generated: return false
	var targets: Dictionary={}
	for section: String in SPANS:
		var row: Dictionary=terrain._batch_by_id.get(section,{})
		var span: Vector2=SPANS[section]
		if row.get("road")!="E04" or row.get("section")!="left" or row.get("start_m")!=span.x or row.get("end_m")!=span.y:
			return false
		for piece: String in ["RightFootway","RightKerb"]:
			var view := terrain.get_node_or_null(section+piece) as MeshInstance3D
			if view==null or view.mesh==null or view.mesh.get_surface_count()!=1:
				return false
			var axes: PackedVector2Array=view.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			if axes.is_empty(): return false
			targets[section+piece]={"view":view,"kerb":piece=="RightKerb","origin":span.x}
	for key: String in targets:
		var item: Dictionary=targets[key]
		var mat:=ShaderMaterial.new()
		mat.shader=FINISH
		mat.set_shader_parameter("kerb",item.kerb)
		mat.set_shader_parameter("origin_m",item.origin)
		mat.set_shader_parameter("concrete",Color("#a7a18e") if item.kerb else Color("#928e85"))
		item.view.material_override=mat
		installed.append(key)
	return true
