extends Node3D
## Original private wearing-course dressing only. UV2 = surveyed (station,offset)
## in metres, with neither line paint, mesh displacement nor route changes.
const FINISH:=preload("res://examples/breakwater_r74/streets/road_wear/PortRoadReinstatement.tres")
const N03_PREFIX := "N03Arm"
const N03_SPANS := [Vector2(42.,107.),Vector2(118.,132.),Vector2(195.,247.),Vector2(348.,384.),Vector2(429.,496.)]
const N03_REPAIRS := [
	[Vector4(49.9,-2.62,.84,.31),Vector4(64.5,2.30,-1.79,.49),Vector4(92.9,3.04,.58,.33)],
	[Vector4(124.6,2.88,.77,.35)],
	[Vector4(199.6,1.94,.97,.40),Vector4(205.1,-2.95,-2.58,.39),Vector4(232.2,2.74,1.39,.45)],
	[Vector4(353.9,-2.78,.82,.46),Vector4(371.4,2.71,-1.54,.48)],
	[Vector4(437.8,2.51,.67,.43),Vector4(453.1,-3.02,-1.61,.31),Vector4(473.3,1.61,.71,.37),Vector4(489.7,2.74,1.24,.49)]
]
const N04_PREFIX := "N04Arm"
const N04_SPANS := [Vector2(17.,26.),Vector2(35.,65.),Vector2(76.,110.),Vector2(139.,165.)]
const N04_REPAIRS := [
	[Vector4(21.2,2.55,.63,.31)],
	[Vector4(40.7,.86,.76,.40),Vector4(53.2,-2.04,-1.35,.43),Vector4(62.,2.80,.58,.31)],
	[Vector4(83.3,2.86,-1.60,.43),Vector4(96.2,-2.38,.85,.37)],
	[Vector4(145.3,2.34,.83,.43),Vector4(157.6,2.91,-1.82,.37)]
]
var mounted: Dictionary = {}

func _ready() -> void:
	var terrain = get_parent().get_node_or_null("R74Terrain")
	if terrain == null:
		return
	_install(terrain,"n03",N03_PREFIX,N03_SPANS,N03_REPAIRS,3.65,.18)
	_install(terrain,"n04",N04_PREFIX,N04_SPANS,N04_REPAIRS,3.50,.80)

func _install(terrain:Node, key:String, prefix:String, spans:Array, repairs:Array, half:float, humidity:float) -> void:
	if terrain.get(key+"_installed")!=true or terrain.get(key+"_spans")!=spans:
		return
	var roads:Array[MeshInstance3D] = []
	for i in spans.size():
		var road:=terrain.get_node_or_null(prefix+str(i+1)+"Carriageway") as MeshInstance3D
		if road==null:
			return
		var uv:PackedVector2Array=road.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		if uv.is_empty():
			return
		roads.append(road)
	for i in roads.size():
		var patches := PackedVector4Array()
		for p: Vector4 in repairs[i]:
			if p.x-absf(p.z)<spans[i].x+1.25 or p.x+absf(p.z)>spans[i].y-1.25 or absf(p.y)+absf(p.w)>half:
				push_error(key+" authored maintenance patch excluded: "+str(p))
				return
			patches.append(p)
		var count := patches.size()
		patches.resize(8)
		var mat:=FINISH.duplicate() as ShaderMaterial
		mat.set_shader_parameter("local_repairs",patches)
		mat.set_shader_parameter("repair_count",count)
		mat.set_shader_parameter("half_width",half)
		mat.set_shader_parameter("service_weather",humidity)
		roads[i].material_override=mat
		mounted[roads[i].name]=count
