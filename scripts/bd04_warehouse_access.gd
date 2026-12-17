extends Node3D
## Iso-grade board-carry route up S19, skate S05 back to the existing apron.
const DECK := preload("res://art/bd04/bd04_warehouse_deck.gdshader")
var _made := false
var _detail := SurfaceTool.new()
var _cube := BoxMesh.new()
var _detail_faces := 0
var _shell_faces := 0
func build() -> void:
	if _made: return
	_made = true
	_strip("S19_WestWalk", -54.0, -50.0, 7.0, -14.0, 0.0, 11.0, 3.0, Color("677279"))
	_solid("S19_FlatTurningDeck", Vector3(-52.0,10.88,-16.0),Vector3(4.0,0.24,4.0),Color("687379"))
	_solid("S19_LinkBridge", Vector3(-49.5,10.89,-16.0),Vector3(1.0,0.22,4.0),Color("687379"))
	_strip("S05_RoofDescent", -47.0, -37.0, 8.0, 36.0, 11.0, 0.0, 5.0, Color("6d7475"))
	_detail.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Measured, narrow stanchions stay below the travel surface and inside the
	# separate ramp footprints, leaving the surrounding service roads clear.
	for x: float in [-53.76,-50.24]:
		for z: float in [-10.0,-4.0,2.0]:
			var top:=11*_fraction(7-z,21,3)-0.22
			_solid("S19SteelStanchion",Vector3(x,top*0.5,z),Vector3(.29,top,.34),Color("475860"))
			_support_detail(x,z,top,.29,.34, -1.0 if x < -52.0 else 1.0)
	for x: float in [-46.68,-37.32]:
		for z: float in [12.0,18.0,24.0]:
			var top:=11*(1-_fraction(z-8,28,5))-.24
			_solid("S05SteelStanchion",Vector3(x,top*0.5,z),Vector3(.34,top,.42),Color("4c5a60"))
			_support_detail(x,z,top,.34,.42, -1.0 if x < -42.0 else 1.0)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .92
	_detail.set_material(mat)
	var supports := MeshInstance3D.new()
	supports.name = "WarehouseSteelConnectionDetails"
	supports.mesh = _detail.commit()
	supports.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(supports)


func _fraction(u: float, length: float, shoulder: float) -> float:
	var v := 0.0
	if u < shoulder:
		v = (u - shoulder / PI * sin(PI*u/shoulder)) * 0.5
	elif u <= length - shoulder:
		v = u - 0.5 * shoulder
	else:
		var rest := length - u
		v = length - shoulder - (rest - shoulder / PI * sin(PI*rest/shoulder)) * 0.5
	return v / (length-shoulder)

func _strip(label: String, lo: float, hi: float, za: float, zb: float, ya: float, yb: float, shoulder: float, color: Color) -> void:
	var length := absf(zb-za)
	var n := ceili(length / 0.30)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(n+1):
		var ratio := float(i) / float(n)
		var y := lerpf(ya,yb,_fraction(ratio*length,length,shoulder))
		if minf(ya,yb) == 0.0: y = maxf(y,0.0025)
		var z := lerpf(za,zb,ratio)
		surface.add_vertex(Vector3(lo,y,z))
		surface.add_vertex(Vector3(hi,y,z))
	for i in n:
		var a := i*2
		var ids := [a,a+1,a+2,a+1,a+3,a+2] if zb > za else [a,a+2,a+1,a+1,a+2,a+3]
		for index: int in ids: surface.add_index(index)
	surface.generate_normals()
	var mesh := surface.commit()
	_piece(label,mesh,mesh.create_trimesh_shape(),Vector3.ZERO,color)
	_ramp_shell(label,lo,hi,za,zb,ya,yb,length,shoulder,n)
	var mat := ShaderMaterial.new()
	mat.shader = DECK
	mat.set_shader_parameter("base",color.darkened(.18))
	mat.set_shader_parameter("edge_lo",lo)
	mat.set_shader_parameter("edge_hi",hi)
	mat.set_shader_parameter("facing",1.0 if zb > za else -1.0)
	mat.set_shader_parameter("chevron_a",10.2 if zb > za else 1.8)
	mat.set_shader_parameter("chevron_b",32.5 if zb > za else -6.9)
	var face := get_node(NodePath(label)).get_child(1) as MeshInstance3D
	face.material_override = mat

func _solid(label: String, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape := BoxShape3D.new()
	shape.size = size
	_piece(label,mesh,shape,at,color)

func _piece(label: String, mesh: Mesh, shape: Shape3D, at: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	body.position = at
	var hit := CollisionShape3D.new()
	hit.shape = shape
	body.add_child(hit)
	var face := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.91
	face.material_override = mat
	face.mesh = mesh
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(face)

# Visuals only. No new bodies or shape changes at these connections.
func _support_detail(x:float,z:float,top:float,w:float,d:float,side:float) -> void:
	var galv := Color("586365")
	var dark := Color("3e494b")
	_joint_box(Vector3(x,.074,z),Vector3(w+.11,.12,d+.17),dark)
	_joint_box(Vector3(x,.144,z),Vector3(w+.08,.036,d+.12),galv)
	_joint_box(Vector3(x,top-.055,z),Vector3(w+.095,.11,d+.16),galv)
	for zz:float in [z-d*.54,z+d*.54]:
		_joint_box(Vector3(x,.176,zz),Vector3(.043,.029,.045),Color("9e9c80"))
	# Short longitudinal knee tucked under the existing solid lip, aligned along the post.
	if top > 1.15:
		var a:=Vector3(x-side*w*.16,top-.75,z)
		var b:=Vector3(a.x,top-.19,z+.56)
		var u:=(b-a).normalized()
		var across:=Vector3.RIGHT
		_joint_box((a+b)*.5,Vector3(.095,a.distance_to(b),.10),galv,Basis(across,u,across.cross(u)))
		_joint_box(Vector3(a.x,a.y,z+.20),Vector3(.12,.26,.075),dark)

func _joint_box(p:Vector3,s:Vector3,c:Color,b:=Basis.IDENTITY) -> void:
	var faces:=_cube.get_faces()
	for i in range(0,faces.size(),3):
		var a:=b*(faces[i]*s)
		var q:=b*(faces[i+1]*s)
		var r:=b*(faces[i+2]*s)
		var n:=(r-a).cross(q-a).normalized()
		for v:Vector3 in [a,q,r]:
			_detail.set_normal(n)
			_detail.set_color(c)
			_detail.add_vertex(p+v)
		_detail_faces+=1

# Closed visible underside with the same eased profile as the ride mesh.
# Render-only: the exact top trimesh still owns all wheel contact.
func _ramp_shell(label:String,lo:float,hi:float,za:float,zb:float,ya:float,yb:float,length:float,shoulder:float,n:int) -> void:
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var forward := zb>za
	for i in n:
		var p0 := float(i)/n
		var p1 := float(i+1)/n
		var z0:=lerpf(za,zb,p0)
		var z1:=lerpf(za,zb,p1)
		var y0:=maxf(lerpf(ya,yb,_fraction(p0*length,length,shoulder)),.0025)
		var y1:=maxf(lerpf(ya,yb,_fraction(p1*length,length,shoulder)),.0025)
		var a:=Vector3(lo,y0,z0)
		var b:=Vector3(hi,y0,z0)
		var c:=Vector3(lo,y1,z1)
		var d:=Vector3(hi,y1,z1)
		var drop:=Vector3.DOWN*.25
		_shell_quad(shell,a,c,a+drop,c+drop,forward,Color("4f5a5d"))
		_shell_quad(shell,d,b,d+drop,b+drop,forward,Color("4f5a5d"))
		_shell_quad(shell,c+drop,d+drop,a+drop,b+drop,forward,Color("424f53"))
	shell.generate_normals()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.94
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	shell.set_material(m)
	var mi:=MeshInstance3D.new()
	mi.name=label+"VisualUnderdeck"
	mi.mesh=shell.commit()
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_shell_faces+=n*6

func _shell_quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,flip:bool,color:Color) -> void:
	for v:Vector3 in ([a,c,b,b,c,d] if flip else [a,b,c,b,d,c]):
		st.set_color(color)
		st.add_vertex(v)

func visual_report() -> Dictionary:
	return {"underdeck_triangles":_shell_faces,"detail_triangles":_detail_faces,"detail_batches":int(has_node("WarehouseSteelConnectionDetails"))}
