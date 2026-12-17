extends MeshInstance3D
## East-side spectator shelter. The whole footing sits outside the closed park.
const WEST_LIMIT := 14.10
const CHARCOAL := Color("394b50")
const TEAL := Color("437672")
const TEAL_LIGHT := Color("65928b")
const CONCRETE := Color("8e9184")
const TIMBER := Color("a28a65")
const CAUTION := Color("b6874d")

func _ready() -> void:
	name = "EastSpectatorShelter"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(19.0,-.27,.5), Vector3(9.3,.72,18.1), Color("686f5f"))
	_box(st, Vector3(18.6,.115,.5), Vector3(7.5,.18,15.8), CONCRETE)
	# Six galvanized posts on the paved court and a long raked canopy.
	for z: float in [-6.5, .5, 7.5]:
		_box(st, Vector3(15.6,1.475,z), Vector3(.17,2.62,.18), CHARCOAL)
		_box(st, Vector3(21.8,1.70,z), Vector3(.17,3.00,.18), CHARCOAL)
		_box(st, Vector3(18.7,2.69,z), Vector3(6.55,.15,.14), TEAL)
	var z_edges := [-7.45, -2.12, 3.12, 8.45]
	for i in range(z_edges.size()-1):
		var a: float = z_edges[i]
		var b: float = z_edges[i+1]
		var tint := TEAL_LIGHT if i == 1 else TEAL
		_quad(st,Vector3(14.78,2.74,a),Vector3(22.58,3.25,a),Vector3(22.58,3.25,b),Vector3(14.78,2.74,b),tint)
		_quad(st,Vector3(14.78,2.63,b),Vector3(22.58,3.14,b),Vector3(22.58,3.14,a),Vector3(14.78,2.63,a),CHARCOAL)
	for z: float in [-7.45,8.45]:
		_quad(st,Vector3(14.78,2.63,z),Vector3(22.58,3.14,z),Vector3(22.58,3.25,z),Vector3(14.78,2.74,z),TEAL)
	for x: float in [14.78,22.58]:
		var y := 2.74 if x < 20.0 else 3.25
		_quad(st,Vector3(x,y-.11,-7.45),Vector3(x,y,-7.45),Vector3(x,y,8.45),Vector3(x,y-.11,8.45),CHARCOAL)
	# Timber benches sit facing the dish. Seat slats don't share planes with mounts.
	for z: float in [-3.2, 4.2]:
		for dz: float in [-1.18,1.18]:
			_box(st, Vector3(18.7,.34,z+dz),Vector3(.49,.31,.15),CHARCOAL)
		for dx: float in [-.19,0.0,.19]:
			_box(st, Vector3(18.7+dx,.515,z),Vector3(.16,.05,2.86),TIMBER)
		_box(st, Vector3(19.03,.79,z),Vector3(.095,.31,2.81),TIMBER)
	_box(st,Vector3(21.49,.89,.5),Vector3(.42,1.40,1.47),CHARCOAL)
	_box(st,Vector3(21.267,1.12,.5),Vector3(.026,.24,1.01),CAUTION)
	st.index()
	mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .88
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _box(st: SurfaceTool, p: Vector3, s: Vector3, tint: Color) -> void:
	var box := BoxMesh.new()
	box.size = s
	var arrays := box.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		st.set_color(tint)
		st.set_normal(normals[index])
		st.add_vertex(p+vertices[index])

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var n := (d-a).cross(b-a).normalized()
	for v: Vector3 in [a,b,c,a,c,d]:
		st.set_color(tint)
		st.set_normal(n)
		st.add_vertex(v)
