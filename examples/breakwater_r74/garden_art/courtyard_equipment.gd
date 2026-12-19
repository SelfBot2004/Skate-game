extends Node3D
## Original courtyard kit for closed look review; no placed obstacles or physics bodies.
const METAL_SCAN := preload("res://art/bd04/phase22/rusty_painted_metal_Diffuse.jpg")
const BOUNDS := Rect2(-2.30,-.78,4.60,1.56)
var finish: Dictionary = {}
var st: Dictionary = {}

func _ready() -> void:
	set_meta("stage_only",true)
	_material("frame",Color("#404c53"),.64,.46)
	_material("slat",Color("#927258"),.79,0.)
	_material("slat_dull",Color("#ad9172"),.78,0.)
	_material("weathered",Color("#bcae96"),.86,.29,METAL_SCAN)
	_material("soil",Color("#534c3b"),1.,0.)
	_material("leaf",Color("#7a8660"),.96,0.,null,true)
	_material("leaf_pale",Color("#9d9f70"),.96,0.,null,true)
	_material("leaf_blue",Color("#667b74"),.96,0.,null,true)
	_material("hardware",Color("#acb6af"),.53,.62)
	_material("bin",Color("#617774"),.79,.23)
	_material("lid",Color("#b1a888"),.82,.16)
	_bench()
	_planter()
	_bin()
	for key: String in st:
		var m := MeshInstance3D.new()
		m.name="Material_"+key
		m.mesh=st[key].commit()
		add_child(m)

func _material(tag: String,c: Color,r: float,metal: float,scan: Texture2D=null,double_sided: bool=false) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=r
	m.metallic=metal
	m.albedo_texture=scan
	if double_sided:
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish[tag]=m

func _bench() -> void:
	var center := Vector3(-1.21,0.,-.05)
	for x: float in [-.76,.76]:
		_box(center+Vector3(x,.026,.02), Vector3(.18,.052,.57),"frame")
		_box(center+Vector3(x,.241,-.14), Vector3(.077,.421,.072),"frame")
		_box(center+Vector3(x,.235,.20), Vector3(.077,.436,.072),"frame")
		_box(center+Vector3(x,.81,-.298), Vector3(.072,.62,.079),"frame",Vector3(-.145,0,0))
		_box(center+Vector3(x,.448,.02),Vector3(.102,.078,.54),"frame")
		_box(center+Vector3(x,.642,.045),Vector3(.078,.045,.52),"frame")
		_box(center+Vector3(x,.547,.18),Vector3(.066,.19,.064),"frame")
		for z: float in [-.16,.18]:
			_pipe(center+Vector3(x,.503,z),center+Vector3(x,.507,z),.012,"hardware")
	_box(center+Vector3(0.,.25,.016),Vector3(1.58,.06,.064),"frame")
	for i in 5:
		_box(center+Vector3(0.,.478,-.216 + i*.102),Vector3(1.96,.048,.091), "slat" if i%2==0 else "slat_dull")
	for i in 4:
		_box(center+Vector3(0.,.658+i*.11,-.265-i*.015),Vector3(1.96,.093,.043), "slat" if i%2==0 else "slat_dull",Vector3(-.134,0,0))

func _planter() -> void:
	var c := Vector3(.59,0.,-.12)
	_box(c+Vector3(0.,.069,0.),Vector3(1.26,.13,.84),"weathered")
	_box(c+Vector3(0.,.28,0.),Vector3(1.31,.34,.85),"weathered")
	_box(c+Vector3(0.,.426,0.),Vector3(1.26,.018,.81),"soil")
	for z: float in [-.405,.405]:
		_box(c+Vector3(0.,.451,z),Vector3(1.36,.048,.075),"hardware")
		_box(c+Vector3(0.,.23,z),Vector3(1.30,.034,.069),"frame")
	for x: float in [-.639,.639]:
		_box(c+Vector3(x,.451,0.),Vector3(.078,.048,.78),"hardware")
		_box(c+Vector3(x,.23,0.),Vector3(.066,.034,.81),"frame")
	for i in 11:
		var x := -.56+i*.112
		_box(c+Vector3(x,.288,.432),Vector3(.022,.242,.021),"frame")
		_box(c+Vector3(x,.288,-.432),Vector3(.022,.242,.021),"frame")
	# Deterministic, wind-leaning tussocks based on original blade triangles.
	for row in 2:
		for col in 5:
			var base := c+Vector3(-.47+col*.225,.433,-.224+row*.40)
			for i in 14:
				var angle := float((i*137+col*81+row*43)%360)*PI/180.
				var stem := Vector3(cos(angle),0.,sin(angle))
				var height := .24+.184*absf(sin(col*1.1+i*1.413+row))
				var spread := .035+.085*absf(sin(i*.87+col*.48))
				var foot := base + stem * (.01+.072*absf(sin(i*.616)))
				var tip := foot + Vector3(.03,height,0.) + stem*spread
				var mid := foot.lerp(tip,.53) + Vector3(0,.03,0.)
				var side := Vector3(-stem.z,0,stem.x)*(.013+.005*absf(sin(i*.49)))
				var group: String = ["leaf","leaf_pale","leaf_blue"][(i+row+col)%3]
				_leaf(foot-side,foot+side,mid+side,group)
				_leaf(foot-side,mid+side,mid-side,group)
				_leaf(mid-side,mid+side,tip,group)

func _bin() -> void:
	var c := Vector3(1.85,0.,.03)
	_box(c+Vector3(0.,.047,0.),Vector3(.60,.094,.54),"frame")
	_box(c+Vector3(0.,.471,0.),Vector3(.53,.802,.49),"bin")
	_box(c+Vector3(0.,.893,0.),Vector3(.582,.087,.52),"lid")
	_box(c+Vector3(0.,.944,-.158),Vector3(.55,.012,.111),"hardware")
	_box(c+Vector3(0.,.795,.248),Vector3(.387,.107,.022),"frame")
	_box(c+Vector3(0.,.804,.262),Vector3(.346,.061,.013),"soil")
	_box(c+Vector3(0.,.659,.251),Vector3(.238,.067,.009),"lid")
	for i in 4:
		_box(c+Vector3(-.185+i*.123,.31,.251),Vector3(.012,.278,.025),"frame")

func _box(center: Vector3,size:Vector3,group: String,euler: Vector3=Vector3.ZERO) -> void:
	var m := BoxMesh.new(); m.size=size
	_primitive(m,Transform3D(Basis.from_euler(euler),center),group)

func _pipe(a: Vector3,b:Vector3,r:float,group: String) -> void:
	var m := CylinderMesh.new()
	m.height=b.distance_to(a)
	m.top_radius=r
	m.bottom_radius=r
	m.radial_segments=8
	m.rings=0
	_primitive(m,Transform3D(Basis.IDENTITY,(a+b)*.5),group)

func _batch(group: String) -> SurfaceTool:
	if not st.has(group):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_material(finish[group])
		st[group]=batch
	return st[group]

func _primitive(m: PrimitiveMesh,t:Transform3D,group: String)->void:
	var out := _batch(group)
	var arr := m.get_mesh_arrays()
	for idx: int in arr[Mesh.ARRAY_INDEX]:
		out.set_normal((t.basis*Vector3(arr[Mesh.ARRAY_NORMAL][idx])).normalized())
		out.set_uv(arr[Mesh.ARRAY_TEX_UV][idx])
		out.add_vertex(t*Vector3(arr[Mesh.ARRAY_VERTEX][idx]))

func _leaf(a:Vector3,b:Vector3,c:Vector3,group:String)->void:
	var out := _batch(group)
	var norm := (c-a).cross(b-a).normalized()
	for p:Vector3 in [a,b,c]:
		out.set_normal(norm)
		out.set_uv(Vector2.ZERO)
		out.add_vertex(p)
