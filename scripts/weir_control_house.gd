extends Node3D
## Original scenery. Entire landmark is north of the sealed park boundary.
const FACADE := preload("res://art/weir/control_wall.png")
const SHALE := Color("536061")
const STEEL := Color("476462")
const CONCRETE := Color("8a8a76")
const AMBER := Color("a58149")
const FACE_Z := -23.05
const STRUCTURE_BACK := -33.0
const MARGIN_FROM_GUARD := 0.775

func _ready() -> void:
	name = "NorthFloodControlHouse"
	var shells := SurfaceTool.new()
	shells.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Main house backed by a low utility wing and retaining shelves. Different Y
	# levels deliberately leave their caps noncoplanar with adjacent surfaces.
	_box(shells, Vector3(0,2.3,(FACE_Z+STRUCTURE_BACK)*.5), Vector3(15.4,4.6,FACE_Z-STRUCTURE_BACK-0.14), Color("a78970"))
	_box(shells, Vector3(0,4.68,-28.0), Vector3(15.8,.20,10.24), CONCRETE)
	_box(shells, Vector3(0,4.91,-28.03), Vector3(15.95,.25,10.3), SHALE)
	_box(shells, Vector3(-5.5,5.2,-29.6), Vector3(2.2,.72,2.7), STEEL)
	_box(shells, Vector3(-5.5,5.62,-29.6), Vector3(2.28,.15,2.75), SHALE)
	_box(shells, Vector3(8.5,1.25,-29.0), Vector3(1.95,2.5,6.3), STEEL)
	_box(shells, Vector3(8.55,2.62,-29.1), Vector3(2.10,.25,6.48), CONCRETE)
	_box(shells, Vector3(0,-.15,-24.3), Vector3(24.2,.24,5.1), CONCRETE)
	_box(shells, Vector3(-10.8,.35,-25.0), Vector3(4.3,.65,.7), SHALE)
	_box(shells, Vector3(11.15,.38,-25.0), Vector3(4.6,.67,.7), SHALE)
	_box(shells, Vector3(0,.08,-22.41), Vector3(1.65,.16,1.15), CONCRETE)
	_box(shells, Vector3(-7.94,2.30,-24.2), Vector3(.27,4.6,.27), STEEL)
	_box(shells, Vector3(-7.94,4.59,-25.0), Vector3(.27,.27,1.43), STEEL)
	_box(shells, Vector3(10.13,1.3,-25.4), Vector3(.26,2.6,.23), STEEL)
	_box(shells, Vector3(12.0,1.3,-25.4), Vector3(.26,2.6,.23), STEEL)
	_box(shells, Vector3(11.06,2.62,-25.4), Vector3(2.12,.19,.27), AMBER)
	var matte := StandardMaterial3D.new()
	matte.roughness = .90
	matte.vertex_color_use_as_albedo = true
	_add_mesh("BatchedMassingAndTrim", shells.commit(), matte)
	var face := QuadMesh.new()
	face.size = Vector2(15.4,4.6)
	var facade_mat := StandardMaterial3D.new()
	facade_mat.roughness = .88
	# Use the offline mip chain. Import owns the pixel data; don't read
	# the atlas back from the renderer and rebuild/upload it on each map entry.
	facade_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	facade_mat.albedo_texture = FACADE
	var front := _add_mesh("BakedFrontElevation", face, facade_mat)
	front.position = Vector3(0,2.3,FACE_Z)
	set_meta("guard_gap_m", MARGIN_FROM_GUARD)
	set_meta("any_gameplay_collision", false)

func _add_mesh(label: String, shape: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = shape
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _box(st: SurfaceTool, center: Vector3, size: Vector3, tint: Color) -> void:
	var hx := size.x*.5
	var hy := size.y*.5
	var hz := size.z*.5
	var p := [Vector3(-hx,-hy,-hz),Vector3(hx,-hy,-hz),Vector3(hx,hy,-hz),Vector3(-hx,hy,-hz),Vector3(-hx,-hy,hz),Vector3(hx,-hy,hz),Vector3(hx,hy,hz),Vector3(-hx,hy,hz)]
	_face(st,p,center,[0,3,2,1],Vector3.FORWARD,tint)
	_face(st,p,center,[4,5,6,7],Vector3.BACK,tint)
	_face(st,p,center,[0,4,7,3],Vector3.LEFT,tint)
	_face(st,p,center,[5,1,2,6],Vector3.RIGHT,tint)
	_face(st,p,center,[3,7,6,2],Vector3.UP,tint)
	_face(st,p,center,[0,1,5,4],Vector3.DOWN,tint)

func _face(st: SurfaceTool, points: Array, center: Vector3, i: Array, normal: Vector3, tint: Color) -> void:
	for k: int in [i[0],i[2],i[1],i[0],i[3],i[2]]:
		st.set_color(tint)
		st.set_normal(normal)
		st.add_vertex(points[k]+center)
