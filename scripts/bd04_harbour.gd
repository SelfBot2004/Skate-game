extends Node3D
## Exterior working berth, wholly on the water side of the playable quay.
var groups: Dictionary={}
var parts:=0
var min_x:=INF
var cube:=BoxMesh.new()
var shaft:=CylinderMesh.new()
const INK:={"concrete":Color("b0a994"),"tide":Color("435956"),"iron":Color("424b4b"),"wood":Color("716252"),"salt":Color("bfc2a8"),"hull":Color("436b6e"),"glass":Color("2f4d60"),"yellow":Color("b38a45")}

func build(water: MeshInstance3D) -> void:
	shaft.height=1.0
	shaft.rings=0
	shaft.radial_segments=10
	shaft.top_radius=.5
	shaft.bottom_radius=.5
	var detailed := not OS.get_cmdline_user_args().has("--bd04-phase22-berth")
	_box("wall_skin" if detailed else "concrete",Vector3(94.56,-.55,-5),Vector3(.26,.96,189.6))
	_box("wall_skin" if detailed else "tide",Vector3(94.57,-1.30,-5),Vector3(.27,.52,189.6))
	_box("wall_skin" if detailed else "concrete",Vector3(94.59,-.042,-5),Vector3(.36,.115,189.6))
	for z:float in [-65.8,-60.6,-54.9,-25.8,-21,-14.8,-9.7,26.8,33.3,39.1,65.6,71.2]:
		_box("concrete",Vector3(94.77,-.65,z),Vector3(.25,1.2,.21))
		_box("iron",Vector3(94.92,-.79,z),Vector3(.25,.96,.31))
	for z:float in [-16.5,49.8]:
		for k:float in [-.28,.28]:
			_rod("yellow",Vector3(94.81,-1.7,z+k),Vector3(94.81,.48,z+k),.048)
			_rod("yellow",Vector3(94.81,.48,z+k),Vector3(94.47,.49,z+k),.048)
		for i in range(8):
			var h:=.04-.23*float(i)
			_rod("yellow",Vector3(94.81,h,z-.28),Vector3(94.81,h,z+.28),.034)
	_pontoon()
	if water:
		var m:=ShaderMaterial.new()
		var sh:=Shader.new()
		sh.code="""shader_type spatial;
render_mode diffuse_lambert,specular_disabled;
varying vec3 world_p;
void vertex(){world_p=VERTEX+vec3(160.0,0.0,-5.0);}
void fragment(){
float wave=sin(world_p.x*.55+sin(world_p.z*.15)*.65+TIME*.25)*sin(world_p.z*.39-world_p.x*.18-TIME*.18);
float e=smoothstep(.55,.98,wave)*.065;
ALBEDO=mix(vec3(.073,.157,.175),vec3(.16,.31,.36),smoothstep(94.5,129.,world_p.x))+vec3(e*.65,e,e);
ROUGHNESS=.93;
}"""
		m.shader=sh
		water.material_override=m
	for key:String in groups:
		var builder:SurfaceTool=groups[key]
		if key=="wall_skin":
			var material:=ShaderMaterial.new()
			material.shader=preload("res://art/bd04/bd04_marine_concrete.gdshader")
			material.set_shader_parameter("exterior",load("res://art/bd04/phase22/concrete_Diffuse.jpg"))
			material.set_shader_parameter("concrete_normal",load("res://art/bd04/phase22/concrete_nor_gl.jpg"))
			builder.set_material(material)
		else:
			var material:=StandardMaterial3D.new()
			material.albedo_color=INK[key]
			material.roughness=.42 if key=="glass" else .9
			builder.set_material(material)
		var vis:=MeshInstance3D.new()
		vis.name="HarbourWallSkin" if key=="wall_skin" else "Harbour"+key.capitalize()
		vis.mesh=builder.commit()
		vis.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(vis)

func report() -> Dictionary:
	return {"ladders":2,"boat":1,"pontoon":1,"batches":groups.size(),"parts":parts,"min_x":min_x}

func _surface(key:String) -> SurfaceTool:
	if not groups.has(key):
		var b:=SurfaceTool.new()
		b.begin(Mesh.PRIMITIVE_TRIANGLES)
		groups[key]=b
	return groups[key]

func _box(key:String,p:Vector3,size:Vector3,b:=Basis.IDENTITY) -> void:
	_append(key,cube,Transform3D(b.scaled_local(size),p))

func _append(key:String,m:Mesh,t:Transform3D) -> void:
	var st:=_surface(key)
	var faces:=m.get_faces()
	for i in range(0,faces.size(),3):
		var a:=t*faces[i]
		var b:=t*faces[i+1]
		var c:=t*faces[i+2]
		var n:=(c-a).cross(b-a).normalized()
		for v:Vector3 in [a,b,c]:
			st.set_normal(n)
			st.add_vertex(v)
			min_x=minf(min_x,v.x)
	parts+=1

func _rod(key:String,a:Vector3,b:Vector3,width:float) -> void:
	var d:=b-a
	var basis_:=Basis(Quaternion(Vector3.UP,d.normalized()))
	_append(key,shaft,Transform3D(basis_.scaled_local(Vector3(width,d.length(),width)),(a+b)*.5))

func _pontoon() -> void:
	var p:=Vector3(97.76,-.91,-19.1)
	_box("iron",p-Vector3.UP*.24,Vector3(2.20,.28,12.30))
	_box("wood",p,Vector3(2.43,.16,12.36))
	for i in range(20):
		_box("concrete",p+Vector3(0,.086,-5.9+i*.62),Vector3(2.34,.012,.026))
	for dz:float in [-5.55,-1.55,2.74,5.58]:
		_rod("iron",p+Vector3(1.10,-1.25,dz),p+Vector3(1.10,.55,dz),.24)
		_box("yellow",p+Vector3(1.10,.545,dz),Vector3(.21,.067,.21))
	var a:=Vector3(94.71,-.13,-15.72)
	var b:=Vector3(96.91,-.87,-15.72)
	_box("iron",(a+b)*.5,Vector3(a.distance_to(b),.10,1.20),Basis(Vector3.BACK,atan2(b.y-a.y,b.x-a.x)))
	for sign:float in [-1.0,1.0]:
		var side:=Vector3(0,.68,.54*sign)
		_rod("iron",a+side,b+side,.042)
		for k:float in [.05,.50,.95]:
			var q:=a.lerp(b,k)+Vector3(0,0,side.z)
			_rod("iron",q,q+Vector3.UP*.68,.038)
	var c:=Vector3(101.52,0,-19.25)
	var s: Array[Vector2]=[Vector2(-4.83,.76),Vector2(-3.64,1.25),Vector2(-.1,1.34),Vector2(2.1,1.16),Vector2(3.84,.71),Vector2(5.06,.06)]
	for i in range(s.size()-1):
		var lo:=s[i]
		var hi:=s[i+1]
		for k:float in [-1.0,1.0]:
			var q0:=c+Vector3(k*lo.y*.69,-1.74,lo.x)
			var q1:=c+Vector3(k*hi.y*.69,-1.74,hi.x)
			var q2:=c+Vector3(k*hi.y,-.56,hi.x)
			var q3:=c+Vector3(k*lo.y,-.56,lo.x)
			_quad("hull",q0,q1,q2,q3,Vector3(k,.23,0).normalized())
			_quad("iron",q3,q2,q2+Vector3.UP*.09,q3+Vector3.UP*.09,Vector3(k,0,0))
		_quad("hull",c+Vector3(-lo.y,-.55,lo.x),c+Vector3(lo.y,-.55,lo.x),c+Vector3(hi.y,-.55,hi.x),c+Vector3(-hi.y,-.55,hi.x),Vector3.UP)
	_quad("hull",c+Vector3(-.52,-1.74,-4.83),c+Vector3(.52,-1.74,-4.83),c+Vector3(.76,-.56,-4.83),c+Vector3(-.76,-.56,-4.83),Vector3.FORWARD)
	_box("salt",c+Vector3(0,.25,-.53),Vector3(1.87,1.62,2.39))
	_box("hull",c+Vector3(0,1.12,-.47),Vector3(2.01,.14,2.53))
	_box("glass",c+Vector3(0,.58,.675),Vector3(1.63,.61,.04))
	for k:float in [-1.0,1.0]:
		_box("glass",c+Vector3(k*.945,.58,-.79),Vector3(.04,.60,1.4))
		var moor:=c+Vector3(-.84,-.48,k*3.1)
		var tie:=p+Vector3(1.1,.5,k*5.3)
		var low:=moor.lerp(tie,.55)-Vector3.UP*.16
		_rod("wood",moor,low,.035)
		_rod("wood",low,tie,.035)
	_rod("iron",c+Vector3(0,1.18,-.68),c+Vector3(0,2.15,-.68),.05)
	_box("yellow",c+Vector3(0,2.14,-.68),Vector3(.11,.14,.1))

func _quad(key:String,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3)->void:
	var surface:=_surface(key)
	var vertices: Array=[a,c,b,a,d,c] if (b-a).cross(c-a).dot(n)>0 else [a,b,c,a,c,d]
	for v:Vector3 in vertices:
		surface.set_normal(n)
		surface.add_vertex(v)
		min_x=minf(min_x,v.x)
	parts+=1
