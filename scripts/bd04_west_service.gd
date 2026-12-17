extends Node3D
## West warehouse switchgear recess, facing the service road.
const ANCHOR := Vector2(-52.0, 14.0)
const RADIUS := 3.1
const INK := Color("333e40")
const STEEL := Color("707b76")
const GREEN := Color("647b6c")
const PALE := Color("797a72")
const OCHRE := Color("c09a52")
const RED := Color("974d3f")
var _mesh := SurfaceTool.new()
var _cube := BoxMesh.new()
var _triangles := 0
var _colliders := 0

func build(ground: Callable) -> void:
	var basis_local := Basis(Vector3.UP, -PI * 0.5 + 0.09)
	var low := INF
	var high := -INF
	for i in 9:
		for j in 7:
			var p := basis_local * Vector3(-2.65 + 5.30 * i / 8.0, 0, -1.45 + 2.90 * j / 6.0)
			var h: float = ground.call(ANCHOR.x + p.x, ANCHOR.y + p.z)
			low = minf(low,h)
			high = maxf(high,h)
	if high - low > .30:
		return
	transform = Transform3D(basis_local,Vector3(ANCHOR.x,high + .035,ANCHOR.y))
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var depth := high - low + .09
	_box(Vector3.DOWN * depth * .5,Vector3(5.30,depth,2.90),PALE)
	_solid("ServicePad",Vector3.DOWN * depth * .5,Vector3(5.30,depth,2.90))
	# Cabinet faces, gaskets, handles, drip lips and passive vents.
	for row: Array in [[-1.07,1.68,1.48],[.58,1.28,1.82]]:
		var x: float = row[0]
		var w: float = row[1]
		var h: float = row[2]
		_box(Vector3(x,.085,-.54),Vector3(w+.13,.17,1.02),INK)
		_box(Vector3(x,h*.5+.17,-.54),Vector3(w,h,.92),GREEN)
		_solid("Switchgear",Vector3(x,(h+.17)*.5,-.54),Vector3(w+.04,h+.17,.98))
		_box(Vector3(x,h+.19,-.53),Vector3(w+.09,.05,1.0),STEEL)
		_box(Vector3(x,h*.5+.21,-.071),Vector3(w-.095,h-.14,.021),INK)
		_box(Vector3(x,h*.5+.21,-.057),Vector3(w-.135,h-.18,.022),GREEN.lightened(.065))
		_box(Vector3(x+w*.36,.77,.004),Vector3(.055,.19,.075),INK)
		_box(Vector3(x+w*.33,1.06,-.04),Vector3(.115,.091,.021),OCHRE)
		for i in 7:
			_box(Vector3(x-w*.14,.31+i*.037,-.037),Vector3(w*.40,.013,.015),INK)
	# Stone backstop and buried power duct below the protective plinth.
	_box(Vector3(0,.31,-1.21),Vector3(5.10,.62,.15),STEEL)
	_solid("Backstop",Vector3(0,.31,-1.21),Vector3(5.10,.62,.15))
	_box(Vector3(1.80,.52,-.76),Vector3(.11,1.04,.12),INK)
	_box(Vector3(1.80,1.18,-.61),Vector3(.38,.46,.33),RED)
	_solid("IsolatorPost",Vector3(1.80,.71,-.68),Vector3(.38,1.42,.47))
	_box(Vector3(1.80,1.27,-.437),Vector3(.17,.055,.026),PALE)
	_box(Vector3(1.80,1.10,-.435),Vector3(.064,.09,.030),INK)
	# Grille sits on the pad; the pad is its contact surface.
	_box(Vector3(0,.013,1.045),Vector3(3.13,.026,.28),INK)
	for i in 24:
		_box(Vector3(-1.49+i*.13,.031,1.045),Vector3(.035,.022,.24),STEEL)
	for s: float in [-1.0,1.0]:
		_box(Vector3(s*2.38,.013,.51),Vector3(.067,.025,1.07),OCHRE)
		_box(Vector3(s*2.21,.013,1.075),Vector3(.40,.025,.063),OCHRE)
	_box(Vector3(.58,1.56,-.034),Vector3(.78,.19,.04),INK)
	var sign := Label3D.new()
	sign.text = "04 / POWER"
	sign.pixel_size=.0051
	sign.font_size=24
	sign.outline_size=1
	sign.modulate=Color("e5d9b9")
	sign.position = Vector3(.58,1.56,-.009)
	add_child(sign)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .85
	_mesh.set_material(mat)
	var shell := MeshInstance3D.new()
	shell.name = "WestServiceBatchedShell"
	shell.mesh = _mesh.commit()
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)

func _box(p: Vector3,s: Vector3,color: Color) -> void:
	var faces := _cube.get_faces()
	for i in range(0,faces.size(),3):
		var a:=faces[i]*s
		var b:=faces[i+1]*s
		var c:=faces[i+2]*s
		var n:=(c-a).cross(b-a).normalized()
		for v: Vector3 in [a,b,c]:
			_mesh.set_normal(n)
			var wear := clampf((v.y + p.y) * .48, 0.0, 1.0)
			_mesh.set_color(color.darkened(.12 * (1.0 - wear)) if color.r > .30 else color)
			_mesh.add_vertex(p+v)
		_triangles+=1

func _solid(label: String,p: Vector3,s: Vector3) -> void:
	var body:=StaticBody3D.new()
	body.name=label
	body.collision_layer=1
	body.collision_mask=0
	body.position=p
	var node:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=s
	node.shape=shape
	body.add_child(node)
	add_child(body,true)
	_colliders+=1

func report() -> Dictionary:
	return {"triangles":_triangles,"colliders":_colliders,"shell_batches":int(has_node("WestServiceBatchedShell"))}
