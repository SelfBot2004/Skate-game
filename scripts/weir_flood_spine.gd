extends MeshInstance3D
## Low bidirectional concrete flood spine. Render and collision share the same triangles.
const CENTER_X := 7.35
const HALF_W := 0.91
const PROFILE := [Vector2(-8.0,-.025),Vector2(-6.4,.12),Vector2(-4.4,.44),
	Vector2(-2.0,.82),Vector2(-.5,1.01),Vector2(.5,1.01),
	Vector2(2.0,.82),Vector2(4.4,.44),Vector2(6.4,.12),Vector2(8.0,-.025)]

func _ready() -> void:
	name = "FloodSpine"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cream := Color("869b94")
	var sides := Color("566965")
	var l := CENTER_X - HALF_W
	var r := CENTER_X + HALF_W
	for i in range(PROFILE.size() - 1):
		var a: Vector2 = PROFILE[i]
		var b: Vector2 = PROFILE[i+1]
		var la := Vector3(l,a.y,a.x)
		var ra := Vector3(r,a.y,a.x)
		var lb := Vector3(l,b.y,b.x)
		var rb := Vector3(r,b.y,b.x)
		_quad(st, la, ra, rb, lb, cream if i != 4 else Color("bdb49c"))
		_quad(st, la, lb, Vector3(l,-.14,b.x), Vector3(l,-.14,a.x), sides)
		_quad(st, rb, ra, Vector3(r,-.14,a.x), Vector3(r,-.14,b.x), sides)
	st.index()
	mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .9
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	var body := StaticBody3D.new()
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	add_child(body)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var normal := (d-a).cross(b-a).normalized()
	for p: Vector3 in [a,b,c,a,c,d]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(p)
