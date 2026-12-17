extends Node3D
## A moored work barge at the water-only berth. Visible cargo handling, no crossings.
const COLORS := {
	"navy":Color("344e54"), "rubber":Color("343839"), "deck":Color("796f59"),
	"rust":Color("935440"), "cream":Color("aaab9a"), "glass":Color("497181"),
	"steel":Color("596969"), "ochre":Color("bc8c43"), "wood":Color("a88658"),
}
var batches: Dictionary = {}
var moving: Dictionary = {}
var trolley: Node3D
var cable: MeshInstance3D
var load_rig: Node3D
var service_time := 5.0
var unit := BoxMesh.new()
var polygons := 0
var min_x := INF

func build() -> void:
	# The playable quay ends at x = 94. Even the mooring lines stay outside.
	var ends := [
		Vector3(110,-.57,19),Vector3(110,-.43,24),Vector3(110,-.33,42),Vector3(110,-.44,50),Vector3(110,-.60,53),
	]
	var widths := [1.65,3.65,3.65,2.95,.85]
	for i in range(ends.size()-1):
		var a:Vector3=ends[i]
		var b:Vector3=ends[i+1]
		var w0:float=widths[i]
		var w1:float=widths[i+1]
		_quad("deck",a+Vector3(-w0,0,0),b+Vector3(-w1,0,0),b+Vector3(w1,0,0),a+Vector3(w0,0,0),Vector3.UP)
		for s:float in [-1.0,1.0]:
			var high:=a+Vector3(s*w0,0,0)
			var h2:=b+Vector3(s*w1,0,0)
			var low:=a+Vector3(s*w0*.77,-1.55,0)
			var l2:=b+Vector3(s*w1*.77,-1.55,0)
			_quad("navy",high,h2,l2,low,Vector3(s,-.15,0).normalized())
			_beam("rubber",high,h2,.18)
			_beam("rust",high.lerp(low,.49),h2.lerp(l2,.49),.13)
	for i:int in [0,4]:
		var p:Vector3=ends[i]
		var w:float=widths[i]
		_quad("navy",p+Vector3(-w,0,0),p+Vector3(w,0,0),p+Vector3(w*.77,-1.5,0),p+Vector3(-w*.77,-1.5,0),Vector3.FORWARD if i==0 else Vector3.BACK)
	for z:float in [26,30,39,45,48.5]:
		_box("rubber",Vector3(106.29,-.75,z),Vector3(.38,.51,.64))
	for z:float in [25.2,44.1]:
		_box("steel",Vector3(105.9,-.2,z),Vector3(.35,.34,.46))
		var hook:=Vector3(106.7,-.13,z+1.5)
		var pier:=Vector3(95.12,.10,z-.2)
		var low:=hook.lerp(pier,.54)-Vector3.UP*.63
		_beam("rubber",pier,low,.044)
		_beam("rubber",low,hook,.044)
	_box("cream",Vector3(110,.76,46.1),Vector3(4.6,2.23,4.48))
	_box("navy",Vector3(110,2.0,46.1),Vector3(4.89,.28,4.81))
	_box("steel",Vector3(110,.97,43.84),Vector3(4.34,.78,.077))
	for x:float in [108.36,109.45,110.54,111.63]:
		_box("glass",Vector3(x,.97,43.79),Vector3(.95,.57,.052))
	for x:float in [107.68,112.32]:
		_box("glass",Vector3(x,.99,46.35),Vector3(.052,.63,2.8))
	_beam("steel",Vector3(110.3,2.11,46.4),Vector3(110.3,3.86,46.4),.08)
	_beam("cream",Vector3(109.55,3.65,46.4),Vector3(111.12,3.65,46.4),.08)
	for x:float in [107.23,112.77]:
		for j in range(7):
			var p:=Vector3(x,-.37,25.4+j*2.75)
			_beam("steel",p,p+Vector3.UP*.82,.061)
		_beam("steel",Vector3(x,.42,25.4),Vector3(x,.42,41.9),.049)
		_beam("steel",Vector3(x,.09,25.4),Vector3(x,.09,41.9),.044)
	# Engine hatches, latches, davit and deck ladder retain a low silhouette.
	for z:float in [37.8,40.0]:
		_box("rubber",Vector3(109.1,-.27,z),Vector3(1.67,.18,1.33))
		_box("steel",Vector3(109.1,-.164,z),Vector3(1.57,.048,1.21))
		for dx:float in [-.53,.53]:
			_box("ochre",Vector3(109.1+dx,-.13,z+.51),Vector3(.12,.066,.16))
	for j in range(4):
		_beam("steel",Vector3(107.63,.07+j*.32,44.52),Vector3(107.63,.07+j*.32,45.03),.057)
	for z:float in [44.48,45.08]:
		_beam("steel",Vector3(107.63,-.22,z),Vector3(107.63,2.0,z),.06)
	_box("navy",Vector3(111.08,2.35,46.93),Vector3(.45,.52,.52))
	_box("cream",Vector3(111.08,2.63,46.93),Vector3(.56,.07,.61))
	_box("cream",Vector3(110.22,-.20,26.6),Vector3(2.34,.28,.96))
	_box("navy",Vector3(110.22,-.031,26.6),Vector3(1.55,.15,.65))
	for dx:float in [-.58,.58]:
		_box("rust",Vector3(110.22+dx,.074,26.62),Vector3(.36,.15,.46))
	_box("rust",Vector3(111.5,.42,35.1),Vector3(1.96,1.43,3.17))
	for j in range(8):
		_box("ochre",Vector3(110.5,.49,33.75+.37*j),Vector3(.06,1.20,.06))
	for x:float in [108.1,112.08]:
		for z:float in [28.3,32.6]:
			_box("steel",Vector3(x,.02,z),Vector3(.62,.74,.63))
			_beam("ochre",Vector3(x,-.27,z),Vector3(x,4.20,z),.195)
	for z:float in [28.3,32.6]:
		_beam("ochre",Vector3(107.96,4.16,z),Vector3(112.20,4.16,z),.26)
		for s:float in [-1,1]:
			_beam("steel",Vector3(110+s*1.9,3.25,z),Vector3(110+s*1.08,4.18,z),.125)
	for x:float in [108.1,112.08]:
		_beam("steel",Vector3(x,4.13,28.26),Vector3(x,4.13,32.66),.18)
	_beam("steel",Vector3(108.08,3.99,30.45),Vector3(112.08,3.99,30.45),.17)
	_berth_gear()
	_flush(batches,self)
	trolley=Node3D.new()
	trolley.name="CargoHoist"
	add_child(trolley)
	load_rig=Node3D.new()
	trolley.add_child(load_rig)
	_box("wood",Vector3(0,-.58,0),Vector3(1.36,.80,1.09),moving)
	for s:float in [-1,1]:
		_box("navy",Vector3(.41*s,-.58,0),Vector3(.083,.85,1.14),moving)
		_beam("steel",Vector3(0,.04,0),Vector3(.61*s,-.16,.40*s),.034,moving)
	_box("ochre",Vector3(0,.065,0),Vector3(.25,.22,.23),moving)
	_flush(moving,load_rig)
	cable=MeshInstance3D.new()
	var m:=StandardMaterial3D.new()
	m.albedo_color=COLORS["rubber"]
	cable.mesh=unit
	cable.material_override=m
	trolley.add_child(cable)
	_set_motion(service_time)

func _process(delta:float) -> void:
	service_time=fposmod(service_time+delta,30.0)
	_set_motion(service_time)

func _set_motion(t:float) -> void:
	if not is_instance_valid(trolley):return
	# A lift clear of the deck before lateral motion; not coupled to physics.
	var pulse:=.5-.5*cos(TAU*t/30.0)
	var x := lerpf(108.72,111.45,smoothstep(.30,.83,pulse))
	var lift := smoothstep(.03,.24,pulse)*(1.0-smoothstep(.84,.99,pulse))
	var y:=lerpf(.67,2.58,lift)
	trolley.position=Vector3(x,3.91,30.45)
	load_rig.position.y=y-3.91
	cable.position.y=(y+.11-3.91)*.5
	cable.scale=Vector3(.026,maxf(.13,3.91-y-.11),.026)

func _faces(data:Dictionary,key:String,t:Transform3D) -> void:
	var vertices:=unit.get_faces()
	for i in range(0,vertices.size(),3):
		var a:=t*vertices[i];var b:=t*vertices[i+1];var c:=t*vertices[i+2]
		_triangle(data,key,a,b,c,(c-a).cross(b-a).normalized())

func _box(key:String,p:Vector3,size:Vector3,data:Dictionary={}) -> void:
	_faces(batches if data.is_empty() and not is_same(data,moving) else data,key,Transform3D(Basis.IDENTITY.scaled_local(size),p))

func _beam(key:String,a:Vector3,b:Vector3,w:float,data:Dictionary={})->void:
	var d:=b-a
	var basis_:=Basis(Quaternion(Vector3.UP,d.normalized()))
	_faces(batches if data.is_empty() and not is_same(data,moving) else data,key,Transform3D(basis_.scaled_local(Vector3(w,d.length(),w)),(a+b)*.5))

func _quad(key:String,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3)->void:
	if (c-a).cross(b-a).dot(n)<0:
		_triangle(batches,key,a,c,b,n)
		_triangle(batches,key,a,d,c,n)
	else:
		_triangle(batches,key,a,b,c,n)
		_triangle(batches,key,a,c,d,n)

func _triangle(data:Dictionary,key:String,a:Vector3,b:Vector3,c:Vector3,n:Vector3)->void:
	if not data.has(key):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		data[key]=st
	var surface:SurfaceTool=data[key]
	for v:Vector3 in [a,b,c]:
		surface.set_normal(n)
		if absf(n.y)>.58: surface.set_uv(Vector2(v.x,v.z)*.32)
		elif absf(n.x)>absf(n.z): surface.set_uv(Vector2(v.z,v.y)*.32)
		else: surface.set_uv(Vector2(v.x,v.y)*.32)
		surface.add_vertex(v)
		if is_same(data,batches):min_x=minf(min_x,v.x)
	polygons+=1

func _flush(data:Dictionary,parent:Node3D)->void:
	var mesh:=ArrayMesh.new()
	for key:String in data:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=COLORS[key]
		mat.roughness=.46 if key=="glass" else .84
		if key in ["deck","navy","wood"]:
			mat.albedo_texture=preload("res://art/bd04/bd04_berth_weather.png")
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var surface:SurfaceTool=data[key]
		surface.set_material(mat)
		surface.commit(mesh)
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func _berth_gear()->void:
	for z:float in [25.,43.9]:
		var p:=Vector3(94.94,-.12,z)
		_box("rust",p,Vector3(.84,.14,.58))
		_box("steel",p+Vector3(0,.04,0),Vector3(.75,.08,.54))
		_box("steel",p+Vector3(-.47,-.30,0),Vector3(.24,.66,.46))
		for x:float in [-.25,.25]:
			for dz:float in [-.20,.20]:
				_gear_cylinder("steel",p+Vector3(x,.095,dz),Vector3.UP,.037,.05)
		_gear_cylinder("navy",p+Vector3(.08,.22,0),Vector3.UP,.15,.34)
		_gear_cylinder("navy",p+Vector3(.12,.38,0),Vector3.RIGHT,.14,.48)
	for z:float in [22.7,29.2,36.7,46.,51.2]:
		var p:=Vector3(94.44,-.83,z)
		_box("steel",p-Vector3(.014,0,0),Vector3(.086,1.05,.42))
		_gear_cylinder("rubber",p+Vector3(.15,0,0),Vector3.UP,.216,.95)
		for y:float in [-.36,.36]:
			for dz:float in [-.19,.19]:
				_box("steel",p+Vector3(.036,y,dz),Vector3(.049,.071,.101))
	var ring:=Vector3(107.64,.83,48.01)
	_box("navy",ring+Vector3(.059,0,0),Vector3(.06,.75,.74))
	for i in 24:
		var a:=TAU*i/24.
		var b:=TAU*(i+1)/24.
		for j in 8:
			var u:=TAU*j/8.
			var v:=TAU*(j+1)/8.
			var mean_u:=(u+v)*.5
			var mean_a:=(a+b)*.5
			var n:=Vector3(cos(mean_u),sin(mean_u)*cos(mean_a),sin(mean_u)*sin(mean_a))
			_quad("cream" if i%6==0 else "rust",ring+_ring(a,u),ring+_ring(b,u),ring+_ring(b,v),ring+_ring(a,v),n)

func _ring(a:float,b:float)->Vector3:
	var r:=.275+.074*sin(b)
	return Vector3(-.075+.074*cos(b),r*cos(a),r*sin(a))

func _gear_cylinder(key:String,p:Vector3,axis:Vector3,r:float,h:float)->void:
	var u:=Vector3.BACK
	var v:=axis.cross(u).normalized()
	var a:=p-axis*h*.5
	var b:=p+axis*h*.5
	for i in 12:
		var t:=TAU*i/12.
		var w:=TAU*(i+1)/12.
		var d:=u*cos(t)+v*sin(t)
		var e:=u*cos(w)+v*sin(w)
		_quad(key,a+d*r,a+e*r,b+e*r,b+d*r,(d+e).normalized())
		_triangle(batches,key,a,a+d*r,a+e*r,-axis)
		_triangle(batches,key,b,b+e*r,b+d*r,axis)
