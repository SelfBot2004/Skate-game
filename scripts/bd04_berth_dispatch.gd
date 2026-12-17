extends Node3D
## Names represent distinct equipment recipes, never extra copies posing as assets.
## Decorative: complete geometry stays at the closed yard / seaward of the retaining face.
const STEEL:=Color("717f7f")
const GALV:=Color("9c9e8c")
const RUBBER:=Color("353c3b")
const YELLOW:=Color("c3a144")
const OXIDE:=Color("995746")
const MOULD:=Color("49655b")
const LIGHT:=Color("d3c9a6")
const SCREEN:=Color("486b6b")
const CONCRETE:=Color("88847a")
var _mesh:SurfaceTool
var _root:Node3D
var _box:=BoxMesh.new()
var _radial:=CylinderMesh.new()
var _wear:ShaderMaterial

func build()->void:
	_radial.height=1.
	_radial.top_radius=.5
	_radial.bottom_radius=.5
	_radial.radial_segments=20
	_radial.rings=0
	_wear=ShaderMaterial.new()
	_wear.shader=preload("res://art/bd04/bd04_kit_wear.gdshader")
	_pad()
	_floor_scale()
	_dispatch_console()
	_wrapper()
	_keg_cage()
	_customs_case()
	_returns_tote()
	_water_level()
	_reach_pole()
	_fire_main()

func _start(label:String,p:Vector3,yaw:=0.)->void:
	_root=Node3D.new()
	_root.name=label
	_root.position=p
	_root.rotation.y=yaw
	add_child(_root)
	_mesh=SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	var normal:Vector3=(c-a).cross(b-a).normalized()
	for v:Vector3 in [a,b,c]:
		_mesh.set_normal(normal)
		_mesh.set_color(col)
		_mesh.add_vertex(v)

func _form(shape:PrimitiveMesh,p:Vector3,size:Vector3,col:Color,b:Basis)->void:
	var ray:=shape.get_faces()
	for j in range(0,ray.size(),3):
		_tri(p+b*(ray[j]*size),p+b*(ray[j+1]*size),p+b*(ray[j+2]*size),col)

func _cub(p:Vector3,s:Vector3,c:Color,b:=Basis.IDENTITY)->void: _form(_box,p,s,c,b)

func _tube(p:Vector3,diameter:float,h:float,c:Color,axis:=Vector3.UP)->void:
	_form(_radial,p,Vector3(diameter,h,diameter),c,Basis(Quaternion(Vector3.UP,axis)))

func _strut(a:Vector3,b:Vector3,size:float,c:Color)->void:
	_cub((a+b)*.5,Vector3(size,a.distance_to(b),size),c,Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func _done()->void:
	var mesh:=MeshInstance3D.new()
	mesh.name="DetailMesh"
	_mesh.set_material(_wear)
	mesh.mesh=_mesh.commit()
	_root.add_child(mesh)

func _pad()->void:
	_start("DispatchWorkPad",Vector3(22.,-.026,105.9))
	# One low yard slab. Short runway to the neighboring cargo pad is left open.
	_cub(Vector3(0,-.025,0),Vector3(12.,.05,6.6),CONCRETE)
	for x:float in [-3.,0.,3.]:
		_cub(Vector3(x,.002,0),Vector3(.016,.004,6.55),CONCRETE.darkened(.28))
	_cub(Vector3(0,.003,-3.14),Vector3(11.65,.004,.041),CONCRETE.darkened(.31))
	_done()

func _floor_scale()->void:
	_start("FloorScale",Vector3(17.20,-.024,104.7))
	_cub(Vector3(0,.064,0),Vector3(1.67,.128,1.52),RUBBER)
	_cub(Vector3(0,.145,0),Vector3(1.54,.042,1.42),GALV)
	_cub(Vector3(0,.047,-.91),Vector3(1.48,.094,.34),STEEL,Basis(Vector3.RIGHT,-.12))
	for x:float in [-.54,.54]:
		_cub(Vector3(x,.169,0),Vector3(.048,.005,1.35),YELLOW)
	for j in 9:
		_cub(Vector3(-.62+float(j)*.15,.169,-.25),Vector3(.022,.005,.82),STEEL)
	_done()

func _dispatch_console()->void:
	_start("DispatchControlPedestal",Vector3(18.42,-.024,105.5))
	_cub(Vector3(0,.064,0),Vector3(.57,.128,.52),CONCRETE)
	_tube(Vector3(0,.56,0),.14,.93,RUBBER)
	_cub(Vector3(0,1.24,0),Vector3(.55,.48,.33),STEEL)
	_cub(Vector3(0,1.32,-.17),Vector3(.44,.20,.03),RUBBER)
	_cub(Vector3(0,1.33,-.19),Vector3(.29,.08,.014),SCREEN)
	_cub(Vector3(0,1.50,-.062),Vector3(.57,.04,.46),GALV)
	for j in 3:
		_tube(Vector3(-.111+j*.111,1.15,-.185),.041,.025,YELLOW if j==2 else GALV,Vector3.FORWARD)
	_done()

func _wrapper()->void:
	_start("StretchWrapTurntable",Vector3(21.0,-.024,104.7))
	_tube(Vector3(0,.063,0),1.81,.126,RUBBER)
	_tube(Vector3(0,.148,0),1.71,.044,GALV)
	for j in 8:
		var a:=TAU*j/8.
		_cub(Vector3(sin(a)*.74,.175,cos(a)*.74),Vector3(.23,.008,.07),RUBBER,Basis(Vector3.UP,a))
	var m:=Vector3(.83,0,.52)
	_cub(m+Vector3.UP*.09,Vector3(.48,.18,.69),OXIDE)
	_cub(m+Vector3.UP*1.12,Vector3(.23,2.08,.245),STEEL)
	_cub(m+Vector3(-.127,1.12,0),Vector3(.033,1.92,.10),RUBBER)
	_cub(m+Vector3.UP*2.18,Vector3(.26,.06,.27),YELLOW)
	_cub(m+Vector3(-.22,1.04,0),Vector3(.28,.29,.36),RUBBER)
	_cub(m+Vector3(-.43,.915,-.045),Vector3(.33,.046,.17),GALV)
	_tube(m+Vector3(-.52,1.16,-.045),.18,.49,LIGHT)
	_done()

func _keg_cage()->void:
	_start("FourKegReturnStillage",Vector3(23.82,-.024,104.23),.085)
	for dx:float in [-.54,.54]:
		_cub(Vector3(dx,.058,0),Vector3(.12,.116,1.09),RUBBER)
		for z:float in [-.51,.51]:
			_cub(Vector3(dx,.52,z),Vector3(.058,.95,.059),STEEL)
		for y:float in [.19,.97]:
			_cub(Vector3(dx,y,0),Vector3(.058,.054,.98),STEEL)
	for z:float in [-.51,.51]:
		for y:float in [.19,.97]:
			_cub(Vector3(0,y,z),Vector3(1.02,.054,.057),STEEL)
	_strut(Vector3(-.50,.23,-.51),Vector3(.50,.88,-.51),.042,OXIDE)
	_cub(Vector3(0,.118,0),Vector3(1.08,.057,1.04),RUBBER)
	for x:float in [-.262,.262]:
		for z:float in [-.255,.255]:
			var p:=Vector3(x,.49,z)
			_tube(p,.39,.65,STEEL)
			for h:float in [-.27,.27]: _tube(p+Vector3.UP*h,.43,.057,GALV)
			_tube(p+Vector3.UP*.33,.13,.035,RUBBER)
	_done()

func _customs_case()->void:
	_start("SealedCustomsCrate",Vector3(25.60,-.024,105.4),-.115)
	for x:float in [-.42,.42]:
		_cub(Vector3(x,.058,0),Vector3(.133,.116,.82),RUBBER)
	for z:float in [-.35,.35]:
		_cub(Vector3(0,.138,z),Vector3(1.04,.058,.11),STEEL)
	_cub(Vector3(0,.47,0),Vector3(.94,.57,.69),RUBBER)
	for x:float in [-.469,.469]:
		for z:float in [-.347,.347]:
			_cub(Vector3(x,.469,z),Vector3(.048,.594,.057),STEEL)
		_cub(Vector3(x,.75,0),Vector3(.046,.065,.68),GALV)
	for z:float in [-.35,.35]:
		_cub(Vector3(0,.75,z),Vector3(.93,.06,.044),GALV)
	_cub(Vector3(0,.50,-.36),Vector3(.30,.053,.048),OXIDE)
	_cub(Vector3(0,.505,-.391),Vector3(.088,.087,.040),GALV)
	_cub(Vector3(-.28,.66,-.351),Vector3(.147,.084,.012),LIGHT)
	_done()

func _tote_ring(p:Vector3,lo:float,hi:float,w:float,d:float,taper:float,col:Color)->void:
	var k:=.085
	var ring: Array[Vector2]=[Vector2(-w+k,-d),Vector2(w-k,-d),Vector2(w,-d+k),Vector2(w,d-k),Vector2(w-k,d),Vector2(-w+k,d),Vector2(-w,d-k),Vector2(-w,-d+k)]
	for i in 8:
		var j:=(i+1)%8
		var a:=p+Vector3(ring[i].x*taper,lo,ring[i].y*taper)
		var b:=p+Vector3(ring[j].x*taper,lo,ring[j].y*taper)
		var u:=p+Vector3(ring[i].x,hi,ring[i].y)
		var v:=p+Vector3(ring[j].x,hi,ring[j].y)
		_tri(a,b,v,col)
		_tri(a,v,u,col)
		_tri(p+Vector3.UP*hi,u,v,col)

func _returns_tote()->void:
	_start("RibbedReturnableTote",Vector3(27.03,-.024,103.85),.17)
	_tote_ring(Vector3.ZERO,.095,.647,.42,.46,.80,MOULD)
	_tote_ring(Vector3.ZERO,.648,.684,.482,.472,1.,GALV)
	_tote_ring(Vector3.ZERO,.685,.717,.456,.446,1.,MOULD)
	for dx:float in [-.33,.33]:
		_cub(Vector3(dx,.048,0),Vector3(.13,.096,.78),RUBBER)
	for x:float in [-.27,0.,.27]:
		for side:float in [-1.,1.]:
			_strut(Vector3(x,.146,side*.366),Vector3(x,.632,side*.455),.044,MOULD.darkened(.14))
	for x:float in [-.28,.28]: _cub(Vector3(x,.644,-.467),Vector3(.073,.093,.041),RUBBER)
	_done()

func _water_level()->void:
	_start("TideGauge",Vector3(94.713,0.,-31.4))
	# Graduated staff on the actual outer concrete face (wall face x 94.705).
	_cub(Vector3(.012,-.73,0),Vector3(.038,1.62,.143),GALV)
	_cub(Vector3(.033,-.745,0),Vector3(.018,1.56,.109),LIGHT)
	for i in 15:
		_cub(Vector3(.044,-1.46+.103*i,-.017 if i%5==0 else -.030),Vector3(.006,.016,.080 if i%5==0 else .043),OXIDE if i%5==0 else RUBBER)
	for y:float in [-1.38,-.77,-.12]:
		_tube(Vector3(.048,y,.070),.039,.016,GALV,Vector3.RIGHT)
	_done()

func _reach_pole()->void:
	_start("EmergencyReachPoleStation",Vector3(94.65,0.,-12.6))
	for z:float in [-.87,.87]:
		_cub(Vector3(0,.06,z),Vector3(.22,.16,.23),RUBBER)
		_tube(Vector3(0,.61,z),.055,1.08,STEEL)
		_strut(Vector3(0,.90,z),Vector3(.17,.90,z),.032,GALV)
		_strut(Vector3(.17,.90,z),Vector3(.17,1.01,z),.028,OXIDE)
	_strut(Vector3(.12,.944,-1.14),Vector3(.12,.944,1.27),.046,YELLOW)
	_strut(Vector3(.12,.947,.72),Vector3(.12,.947,1.28),.055,RUBBER)
	_strut(Vector3(.12,.944,-1.10),Vector3(.12,1.10,-1.32),.045,GALV)
	_strut(Vector3(.12,1.10,-1.32),Vector3(.12,1.22,-1.27),.045,GALV)
	_cub(Vector3(.01,1.17,-.55),Vector3(.047,.18,.48),MOULD)
	_cub(Vector3(-.019,1.172,-.54),Vector3(.015,.062,.34),LIGHT)
	_done()

func _fire_main()->void:
	_start("FireWaterStandpipe",Vector3(94.64,0.,8.8))
	_cub(Vector3(.01,-.024,0),Vector3(.44,.08,.50),CONCRETE)
	_cub(Vector3(0,.064,0),Vector3(.30,.10,.24),RUBBER)
	_strut(Vector3(-.18,.20,0),Vector3(.04,.2,0),.106,STEEL)
	_tube(Vector3(0,.54,0),.126,.84,OXIDE)
	_tube(Vector3(0,.84,0),.194,.082,GALV)
	_tube(Vector3(.06,.58,0),.133,.19,STEEL,Vector3.RIGHT)
	_tube(Vector3(.179,.58,0),.17,.073,OXIDE,Vector3.RIGHT)
	_tube(Vector3(0,1.065,0),.05,.23,GALV)
	for i in 12:
		var a:=TAU*i/12.
		var b:=TAU*(i+1)/12.
		var q:=Vector3(0,1.185,0)
		_strut(q+Vector3(cos(a),0,sin(a))*.137,q+Vector3(cos(b),0,sin(b))*.137,.034,OXIDE)
		if i%3==0: _strut(q,q+Vector3(cos(a),0,sin(a))*.125,.021,STEEL)
	_done()
