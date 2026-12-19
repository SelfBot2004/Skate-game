extends Node3D
## Closed castings: decorative, not drainage/utility infrastructure, no colliders.
const STATIONS := [Vector2(304.50,-3.22),Vector2(327.25,3.19)]
const PAVEMENT := preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
var terrain: Node3D
var pieces := 0

func _ready() -> void:
	terrain = get_parent().get_node_or_null("R74Terrain")
	if terrain == null or not terrain.has_method("n02_east_surface_y"):
		return
	var carriageway := terrain.get_node_or_null("N02EastCarriageway") as MeshInstance3D
	if carriageway == null:
		return
	var asphalt := PAVEMENT.duplicate() as ShaderMaterial
	asphalt.set_shader_parameter("repair_utility_su", STATIONS[0] + Vector2(0.2,0.3))
	asphalt.set_shader_parameter("repair_edge_su", Vector2(332.25,2.61))
	carriageway.material_override = asphalt
	_fit(STATIONS[0], false)
	_fit(STATIONS[1], true)

func _material(colour: Color, metalness: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metalness
	mat.roughness = rough
	return mat

func _fit(su: Vector2, chamber: bool) -> void:
	var item := Node3D.new()
	item.name = "ClosedGullyInspection" if chamber else "IsolatedCableDuct"
	add_child(item)
	var surround := _material(Color("#474342"),0.43,0.9)
	var bed := _material(Color("#242423"),0.40,0.91)
	var lid := _material(Color("#383738") if chamber else Color("#373534"),0.65,0.81)
	var tread := _material(Color("#676263"),0.63,0.71)
	var seam := _material(Color("#252423"),0.18,0.93)
	var length := 0.62 if chamber else 0.56
	var width := 0.65 if chamber else 0.37
	_quad(item,"Sawcut",su,Vector2(length+0.026,width+0.026),0.0016,seam)
	_quad(item,"CastFrame",su,Vector2(length,width),0.0020,surround)
	_quad(item,"PressedSeam",su,Vector2(length-0.052,width-0.052),0.0024,bed)
	_quad(item,"SealedLid",su,Vector2(length-0.069,width-0.069),0.0028,lid)
	for x in range(-2,3):
		for z in range(-2 if chamber else -1,3 if chamber else 2):
			var tick_offset := Vector2(x*.087,z*.084 + float(abs(x)%2)*.017)
			_diamond(item,"Emboss", su+tick_offset,Vector2(.015,.027),.0033,tread)
	for side in [-1.0,1.0]:
		_quad(item,"LiftingKey",su+Vector2(side*(length*.43-.016),0),Vector2(.023,.055),.0033,bed)
		_diamond(item,"CastLock",su+Vector2(side*(length*.48-.028), width*.38),Vector2(.014,.014),.0030,tread)

func _world(su: Vector2, raise_m: float) -> Vector3:
	var middle: Vector3 = terrain.n02_east_center_at(su.x)
	var right: Vector2 = terrain.n02_east_right_at(su.x)
	var y: float = terrain.n02_east_surface_y(su.x,su.y)
	return to_local(terrain.to_global(Vector3(middle.x+right.x*su.y,y+raise_m,middle.z+right.y*su.y)))

func _quad(parent: Node3D, label: String, su: Vector2, size: Vector2, raise_m: float, mat: Material) -> void:
	var half := size*.5
	_face(parent,label,su,[Vector2(-half.x,-half.y),Vector2(half.x,-half.y),Vector2(half.x,half.y),Vector2(-half.x,half.y)],raise_m,mat)

func _diamond(parent: Node3D, label: String, su: Vector2, size: Vector2, raise_m: float, mat: Material) -> void:
	var half := size*.5
	_face(parent,label,su,[Vector2(-half.x,0),Vector2(0,-half.y),Vector2(half.x,0),Vector2(0,half.y)],raise_m,mat)

func _face(parent: Node3D, label: String, su: Vector2, p: Array[Vector2], raise_m: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var axes := [_world(su+p[0],raise_m),_world(su+p[1],raise_m),_world(su+p[2],raise_m),_world(su+p[3],raise_m)]
	var winding: Array[int] = [0,1,2,0,2,3]
	if (axes[1]-axes[0]).cross(axes[2]-axes[0]).y > 0:
		winding = [0,2,1,0,3,2]
	for k in winding:
		st.set_normal(Vector3.UP)
		st.add_vertex(axes[k])
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh,true)
	pieces += 1
