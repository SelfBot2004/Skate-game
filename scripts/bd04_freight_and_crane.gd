extends Node3D
const S01 := &"bd04_baggage_island"
const S02 := &"bd04_loading_platform"
const S03 := &"bd04_crane_transfer"
const TOE := .018
var built := false

func build() -> void:
	if built: return
	built = true
	_make(S01,-11.5,[Vector3(15,TOE,0),Vector3(18,.45,0),Vector3(25,.45,0),Vector3(28,TOE,0)],Color("8e9183"),Color("c6a165"))
	_make(S02,-11.5,[Vector3(-16,TOE,0),Vector3(-10,1.2,0),Vector3(4,1.2,0),Vector3(10,TOE,0)],Color("7f958c"),Color("b9a06d"))
	_make(S03,7.5,[Vector3(-32,2.8,0),Vector3(-31.8,2.8,0),Vector3(-28.2,2.8,0),Vector3(-28,2.8,0),Vector3(-16,.76,0),Vector3(-10,1.45,.16)],Color("7a827e"),Color("c59a50"))
	_make(&"bd04_crane_catch",7.5,[Vector3(-7.2,.94,-.16),Vector3(5.75,TOE,0),Vector3(8,TOE,0)],Color("87968d"),Color("a6b989"))
	_side_entry()
	_sign("FREIGHT SKILLS",Vector3(-16.85,1.2,28.6),Color("e7cf9f"))
	_sign("CRANE TRANSFER",Vector3(11.2,3.65,-32.3),Color("ecd097"))

func entry(line: StringName) -> Dictionary:
	if line==S01:
		return {"spawn":to_global(Vector3(-11.5,.40,33.0)),"heading":-global_basis.z.normalized(),"exit_z":12.3}
	if line==S02:
		return {"spawn":to_global(Vector3(-11.5,.40,12.6)),"heading":-global_basis.z.normalized(),"exit_z":-19.0}
	if line==S03:
		return {"spawn":to_global(Vector3(7.5,3.15,-31.6)),"heading":global_basis.z.normalized(),"exit_z":20.0}
	if line==&"bd04_freight_bypass":
		return {"spawn":to_global(Vector3(-5.25,.40,33)),"heading":-global_basis.z.normalized(),"exit_z":-19.0}
	return {}

static func _curve(a: Vector3,b: Vector3,z: float) -> float:
	var d := b.x-a.x
	var u := clampf((z-a.x)/d,0,1)
	var u2 := u*u
	var u3 := u2*u
	return (2*u3-3*u2+1)*a.y+(u3-2*u2+u)*d*a.z+(-2*u3+3*u2)*b.y+(u3-u2)*d*b.z

func _make(id: StringName,x: float,knots: Array[Vector3],surface: Color,edge: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := PackedVector2Array()
	rows.append(Vector2(knots[0].x,knots[0].y))
	for i in range(knots.size()-1):
		var a := knots[i]
		var b := knots[i+1]
		var count := ceili((b.x-a.x)/.24)
		for j in range(1,count+1):
			var z := lerpf(a.x,b.x,float(j)/float(count))
			rows.append(Vector2(z,_curve(a,b,z)))
	var cols: Array[float] = [-4.5,-4.32,-4.12,4.12,4.32,4.5]
	for i in range(rows.size()-1):
		var a := rows[i]
		var b := rows[i+1]
		for j in range(cols.size()-1):
			var tint := edge if j in [1,3] or (id==S03 and b.x>=-10.001) else surface
			_quad(st,Vector3(x+cols[j],a.y,a.x),Vector3(x+cols[j+1],a.y,a.x),Vector3(x+cols[j+1],b.y,b.x),Vector3(x+cols[j],b.y,b.x),tint)
		for flank: float in [-4.5,4.5]:
			if id == S03 and flank < 0.0 and a.x >= -31.801 and b.x <= -28.199: continue
			var h0:=Vector3(x+flank,a.y,a.x)
			var h1:=Vector3(x+flank,b.y,b.x)
			var low0:=Vector3(h0.x,0,h0.z)
			var low1:=Vector3(h1.x,0,h1.z)
			if flank<0: _quad(st,low0,h0,h1,low1,Color("505e61"))
			else: _quad(st,h0,low0,low1,h1,Color("505e61"))
	for i in [0,rows.size()-1]:
		var section:=rows[i]
		if section.y<=TOE+.002: continue
		var a:=Vector3(x-4.5,0,section.x)
		var b:=Vector3(x+4.5,0,section.x)
		var c:=Vector3(b.x,section.y,b.z)
		var d:=Vector3(a.x,section.y,a.z)
		if i==0: _quad(st,b,a,d,c,Color("505e61"))
		else: _quad(st,a,b,c,d,Color("505e61"))
	st.generate_normals()
	var mesh:=st.commit()
	var visual:=MeshInstance3D.new()
	visual.name=String(id)+"_mesh"
	visual.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.9
	visual.material_override=mat
	add_child(visual)
	var body:=StaticBody3D.new()
	body.name=String(id)+"_support"
	body.add_to_group(String(id))
	body.collision_layer=1
	body.collision_mask=0
	add_child(body)
	var c:=CollisionShape3D.new()
	var shape:=mesh.create_trimesh_shape()
	shape.backface_collision=true
	c.shape=shape
	body.add_child(c)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	for pt:Vector3 in [a,b,c,a,c,d]:
		st.set_color(color)
		st.set_uv(Vector2(pt.x,pt.z)/4.0)
		st.add_vertex(pt)

func _sign(caption:String,at:Vector3,color:Color)->void:
	var sign_node:=Label3D.new()
	sign_node.text=caption
	sign_node.position=at
	sign_node.modulate=color
	sign_node.pixel_size=.006
	sign_node.font_size=33
	sign_node.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign_node)


func _side_entry() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(56):
		var a:=float(i)/56.0
		var b:=float(i+1)/56.0
		var xa:=lerpf(-10,3,a)
		var xb:=lerpf(-10,3,b)
		var ya:=lerpf(TOE,2.8,(1-cos(PI*a))*0.5)
		var yb:=lerpf(TOE,2.8,(1-cos(PI*b))*0.5)
		_quad(st,Vector3(xa,ya,-31.8),Vector3(xb,yb,-31.8),Vector3(xb,yb,-28.2),Vector3(xa,ya,-28.2),Color("777e75"))
	st.generate_normals()
	var mesh:=st.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.90
	mesh.surface_set_material(0,material)
	var vis:=MeshInstance3D.new()
	vis.mesh=mesh
	add_child(vis)
	var body:=StaticBody3D.new()
	body.name="CraneWalkUp"
	body.collision_layer=1
	var shape:=CollisionShape3D.new()
	shape.shape=mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)
