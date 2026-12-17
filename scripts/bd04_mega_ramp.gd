extends Node3D
## Local +Z is riding direction. Absolute BD-04 origin is X=-79, north=0,
## before the parent applies its single site transform.
const START := -72.0
const END := 65.0
const WIDTH := 22.0
const KNOTS := [Vector2(-72,15), Vector2(-64,15), Vector2(-38,0), Vector2(-20,2.4), Vector2(-2.25,0), Vector2(65,0)]
const BRAKE_START := 20.0
const BRAKE_END := 56.0

static func profile(z: float) -> float:
	for i in range(KNOTS.size() - 1):
		var a: Vector2 = KNOTS[i]
		var b: Vector2 = KNOTS[i+1]
		if z <= b.x:
			var u := clampf((z-a.x)/(b.x-a.x),0,1)
			return lerpf(a.y,b.y,(1-cos(PI*u))*0.5)
	return 0.0

func build() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ceili((END-START)*4)
	for i in n:
		var za := lerpf(START, END, float(i)/n)
		var zb := lerpf(START, END, float(i+1)/n)
		for j in 3:
			var xa: float = [-11.0,-9.0,9.0][j]
			var xb: float = [-9.0,9.0,11.0][j]
			var a := Vector3(xa,profile(za),za)
			var b := Vector3(xb,profile(za),za)
			var c := Vector3(xa,profile(zb),zb)
			var d := Vector3(xb,profile(zb),zb)
			for v in [a,b,c,b,d,c]:
				st.set_color(Color("54636c") if j == 1 else Color("958560"))
				st.set_uv(Vector2(v.x,v.z)*0.25)
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	mesh.surface_set_material(0,mat)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	add_child(visual)
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	# Narrow structural bents beneath the deck, out of the west walk-back.
	for z: float in [-68,-59,-52,-46,-24,-15]:
		var height:=profile(z)-0.27
		if height<0.20: continue
		for x: float in [-8.0,8.0]:
			_bent(Vector3(x,height*.5,z),Vector3(.34,height,.36))
		_bent(Vector3(0,height-.17,z),Vector3(17.0,.27,.28))

func _bent(p: Vector3,size: Vector3) -> void:
	var body:=StaticBody3D.new()
	body.name="MegaSupport"
	body.collision_layer=1
	body.position=p
	var shape:=BoxShape3D.new()
	shape.size=size
	var c:=CollisionShape3D.new()
	c.shape=shape
	body.add_child(c)
	var mesh:=BoxMesh.new()
	mesh.size=size
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("465a64")
	m.roughness=.93
	mesh.material=m
	var v:=MeshInstance3D.new()
	v.mesh=mesh
	body.add_child(v)
	add_child(body)
