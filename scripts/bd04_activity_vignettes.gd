extends Node3D
## Grounded working groups placed outside the skating lanes. No moving collisions.
const COLOUR := {"iron":"48575b","metal":"738181","roof":"596766","ochre":"af8b47","wood":"8b7256","cream":"b3b49f","glass":"405d6b","rubber":"333b3e","concrete":"787e77"}
const CENTRES := [Vector2(35,-44),Vector2(78,42),Vector2(-43,77)]
const LIMITS := [5.82,4.85,6.26]
var _grade: Callable
var _base: Vector3
var _basis: Basis
var _surfaces: Dictionary = {}
var _cube := BoxMesh.new()
var _cylinder := CylinderMesh.new()
var _triangles := 0
var _zone := 0
var _radii := [0.0,0.0,0.0]
var _solids := 0

func build(ground:Callable)->void:
	_grade=ground
	_cylinder.radial_segments=12
	_cylinder.rings=0
	_cylinder.height=1.0
	for i in range(CENTRES.size()):
		_zone=i
		var p:Vector2=CENTRES[i]
		_base=Vector3(p.x,ground.call(p.x,p.y),p.y)
		_basis=Basis(Vector3.UP,deg_to_rad([-13.0,12.0,-8.0][i]))
		match i:
			0: _canopy()
			1: _spools()
			2: _lorry()
	for k:String in _surfaces:
		var st:SurfaceTool=_surfaces[k]
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(COLOUR[k])
		m.roughness=.43 if k=="glass" else .91
		st.set_material(m)
		var mi:=MeshInstance3D.new()
		mi.name="Cargo_"+k
		mi.mesh=st.commit()
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _canopy()->void:
	for x:float in [-4.7,.1,4.68]:
		for z:float in [-2.06,2.06]:
			var g:=_height(x,z)
			_box("concrete",Vector3(x,g+.10,z),Vector3(.43,.22,.43))
			_block("CanopyPost","iron",Vector3(x,(3.4+g)*.5,z),Vector3(.16,3.4-g,.16))
			_rod("metal",Vector3(x,2.65,z),Vector3(x+(.53 if x<=0.1 else -.53),3.41,z),.07)
		_rod("iron",Vector3(x,3.41,-2.21),Vector3(x,3.41,2.21),.16)
	for z:float in [-2.06,0,2.06]:_rod("iron",Vector3(-4.83,3.41,z),Vector3(4.83,3.41,z),.135)
	var pitch:=Basis(Vector3.RIGHT,-.08)
	_block("CanopyRoof","roof",Vector3(0,3.55,0),Vector3(10.15,.14,4.99),pitch)
	for i in range(16):
		_box("metal",Vector3(-4.76+i*.625,3.633,0),Vector3(.039,.025,4.97),pitch)
	_box("iron",Vector3(0,3.14,2.33),Vector3(3.6,.35,.09))
	_sign("MARSHALLING / BAY 4",Vector3(0,3.14,2.385),.007)
	for row:Array in [[-3.25,1.36,1.08],[-1.65,1.11,.86],[2.22,1.50,1.14],[3.77,1.12,.76]]:
		var x:float=row[0];var w:float=row[1];var h:float=row[2]
		var g:=_height(x,-1.44)
		_box("wood",Vector3(x,g+.10,-1.44),Vector3(w,.19,.92))
		_block("CargoCage","cream",Vector3(x,g+.2+h*.5,-1.44),Vector3(w,h,.91))
		for s:float in [-1,1]:
			_box("ochre",Vector3(x,g+.18+h*.68,-1.44+s*.467),Vector3(w,.06,.03))
			for q:float in [-1,1]:_box("metal",Vector3(x+q*w*.499,g+.19+h*.5,-1.44+s*.455),Vector3(.048,h+.10,.049))

func _spools()->void:
	for i in range(3):
		var x:float=[-2.65,-.21,2.19][i]
		var z:float=[-.28,-.63,-.43][i]
		var dia:float=[1.65,1.95,1.37][i]
		var w:float=[.80,1.11,.76][i]
		var g:=_height(x,z)
		var mid:=Vector3(x,g+dia*.50,z)
		_box("iron",Vector3(x,g+.07,z),Vector3(w+.36,.15,dia+.15))
		_rod("rubber",mid-Vector3.RIGHT*w*.52,mid+Vector3.RIGHT*w*.52,dia*.79,true)
		for s:float in [-1,1]:
			var a:=mid+Vector3.RIGHT*w*.50*s
			_rod("wood",a,a+Vector3.RIGHT*.11*s,dia,true)
			_rod("metal",a+Vector3.RIGHT*.11*s,a+Vector3.RIGHT*.17*s,dia*.26,true)
			_rod("iron",a+Vector3.RIGHT*.17*s,a+Vector3.RIGHT*.205*s,dia*.12,true)
			_box("ochre",Vector3(x+s*w*.42,g+.13,z+.50),Vector3(.13,.22,.23))
		_collider("CableSpool",mid,Vector3(w+.23,dia,dia))
	for x:float in [-3.45,3.35]:
		var g:=_height(x,-1.70)
		_box("ochre",Vector3(x,g+.43,-1.70),Vector3(.12,.88,.12))
	_rod("iron",Vector3(-3.45,.31,-1.7),Vector3(3.35,.31,-1.7),.08)

func _lorry()->void:
	_box("iron",Vector3(0,.58,-.43),Vector3(1.67,.28,8.29))
	_box("metal",Vector3(0,.86,-1.16),Vector3(2.41,.21,6.35))
	_collider("Flatbed",Vector3(0,.54,-.86),Vector3(2.41,.85,7.0))
	_box("roof",Vector3(0,1.41,2.68),Vector3(2.30,1.51,2.02))
	_box("roof",Vector3(0,2.22,2.64),Vector3(2.24,.33,1.91),Basis(Vector3.RIGHT,.075))
	_collider("Cab",Vector3(0,1.21,2.69),Vector3(2.34,2.19,2.06))
	_box("glass",Vector3(0,1.85,3.71),Vector3(1.99,.64,.046))
	_box("iron",Vector3(0,1.185,3.73),Vector3(1.22,.33,.071))
	for i in range(4):_box("metal",Vector3(0,1.096+.059*i,3.774),Vector3(1.10,.025,.020))
	_box("metal",Vector3(0,.7,3.73),Vector3(2.35,.23,.20))
	for s:float in [-1,1]:
		_box("glass",Vector3(s*1.164,1.82,2.88),Vector3(.034,.62,1.02))
		_box("metal",Vector3(s*1.171,1.42,2.89),Vector3(.028,.040,.21))
		_rod("iron",Vector3(s*1.14,1.94,3.21),Vector3(s*1.45,1.94,3.31),.038)
		_box("metal",Vector3(s*1.45,1.89,3.33),Vector3(.151,.21,.094))
		_box("cream",Vector3(s*.88,1.05,3.74),Vector3(.27,.18,.066))
		_box("ochre",Vector3(s*.95,.85,-4.39),Vector3(.25,.12,.06))
		for z:float in [-3.31,-2.11,2.53]:
			var wheel:=Vector3(0,.462,z)
			_rod("rubber",wheel+Vector3.RIGHT*s*.86,wheel+Vector3.RIGHT*s*1.22,.94,true)
			_rod("metal",wheel+Vector3.RIGHT*s*1.22,wheel+Vector3.RIGHT*s*1.267,.51,true)
			_rod("iron",wheel+Vector3.RIGHT*s*1.267,wheel+Vector3.RIGHT*s*1.282,.24,true)
	for z:float in [-2.71,-.99,.70]:
		_box("wood",Vector3(0,1.00,z),Vector3(1.95,.15,1.36))
		_block("TiedFreight","cream",Vector3(0,1.54,z),Vector3(1.81,.92,1.27))
		for x:float in [-.48,.48]:
			_box("ochre",Vector3(x,2.005,z),Vector3(.043,.022,1.306))
			for s:float in [-1,1]:
				_box("ochre",Vector3(x,1.54,z+s*.646),Vector3(.043,.94,.025))
	_sign("QUAY SERVICE 12",Vector3(0,1.48,3.730),.0054)

func _height(x:float,z:float)->float:
	var p:=_base+_basis*Vector3(x,0,z)
	return float(_grade.call(p.x,p.z))-_base.y

func _sign(s:String,p:Vector3,sz:float)->void:
	var n:=Label3D.new()
	n.text=s
	n.pixel_size=sz
	n.font_size=30
	n.outline_size=2
	n.modulate=Color("e2ddca")
	n.position=_base+_basis*p
	n.rotation.y=atan2(_basis.z.x,_basis.z.z)
	add_child(n)

func _block(label:String,k:String,p:Vector3,s:Vector3,b:=Basis.IDENTITY)->void:
	_box(k,p,s,b)
	_collider(label,p,s,b)

func _collider(label:String,p:Vector3,s:Vector3,b:=Basis.IDENTITY)->void:
	var body:=StaticBody3D.new()
	body.name=label
	body.collision_layer=1
	body.collision_mask=0
	body.transform=Transform3D(_basis*b,_base+_basis*p)
	var shape:=BoxShape3D.new()
	shape.size=s
	var mount:=CollisionShape3D.new()
	mount.shape=shape
	body.add_child(mount)
	add_child(body,true)
	_solids+=1

func _box(k:String,p:Vector3,s:Vector3,b:=Basis.IDENTITY)->void:
	_geom(k,_cube,p,s,b)

func _rod(k:String,a:Vector3,b:Vector3,w:float,round_:=false)->void:
	var d:=b-a
	var t:=Basis(Quaternion(Vector3.UP,d.normalized()))
	_geom(k,_cylinder if round_ else _cube,(a+b)*.5,Vector3(w,d.length(),w),t)

func _geom(k:String,mesh:Mesh,p:Vector3,s:Vector3,b:Basis)->void:
	if not _surfaces.has(k):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[k]=st
	var st:SurfaceTool=_surfaces[k]
	var tr:=Transform3D((_basis*b).scaled_local(s),_base+_basis*p)
	var faces:=mesh.get_faces()
	for i in range(0,faces.size(),3):
		var a:=tr*faces[i];var q:=tr*faces[i+1];var c:=tr*faces[i+2]
		var n:=(c-a).cross(q-a).normalized()
		for v:Vector3 in [a,q,c]:
			st.set_normal(n)
			st.add_vertex(v)
			_radii[_zone]=maxf(_radii[_zone],Vector2(v.x-_base.x,v.z-_base.z).length())
		_triangles+=1

func report()->Dictionary:
	return {"groups":3,"triangles":_triangles,"batches":_surfaces.size(),"colliders":_solids,"radii":_radii}
