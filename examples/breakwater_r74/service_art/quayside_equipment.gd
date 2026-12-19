extends Node3D
## Original closed-preview port utility bay. Art only. Instance only behind an existing
## verified physical boundary, with operations/navigation clearance separately screened.
const WEATHERED_STEEL := preload("res://art/bd04/phase22/rusty_painted_metal_Diffuse.jpg")
const APRON_CONCRETE := preload("res://art/bd04/practice/concrete_albedo.webp")
const BOUNDS := Rect2(-1.740, -.76, 3.48, 1.52)

var batches: Dictionary = {}
var mats: Dictionary = {}

func _ready() -> void:
	set_meta("public_release", false)
	set_meta("purpose", "closed-qa design staging only")
	_material("concrete", Color("#b9b7a9"), .91, 0., APRON_CONCRETE)
	_material("steel", Color("#97a39c"), .78, .30, WEATHERED_STEEL)
	_material("cabinet", Color("#658079"), .54, .31)
	_material("metal", Color("#8f9da0"), .47, .74)
	_material("black", Color("#2d3437"), .94, .02)
	_material("dust", Color("#a27e51"), .85, .0)
	_material("plate", Color("#e2ca91"), .59, .10)
	_material("gray", Color("#737771"), .72, .22)
	_slab()
	_switch_cabinet()
	_service_pedestal()
	_storage_crate()
	for group: String in batches:
		var st: SurfaceTool = batches[group]
		st.set_material(mats[group])
		var mi := MeshInstance3D.new()
		mi.name = "Finish_" + group
		mi.mesh = st.commit()
		add_child(mi)

func _material(key: String, color: Color, rough: float, steel: float, texture: Texture2D = null) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = steel
	m.albedo_texture = texture
	mats[key] = m

func _slab() -> void:
	_box(Vector3(0., .023, 0.), Vector3(3.48,.046,1.52),"concrete")
	# Four lips are paint-recess cues, not physical pavement boundaries.
	for x: float in [-1.3, -.44, .44, 1.3]:
		_box(Vector3(x,.048,.714),Vector3(.24,.003,.021),"plate")
	for x: float in [-1.52,1.52]:
		_box(Vector3(x,.048,-.03),Vector3(.009,.003,1.32),"gray")

func _switch_cabinet() -> void:
	var x := -.78
	_box(Vector3(x,.076,-.26),Vector3(1.58,.06,.75),"gray")
	_box(Vector3(x,.152,-.26),Vector3(1.49,.09,.70),"black")
	_box(Vector3(x,.828,-.263),Vector3(1.53,1.26,.65),"cabinet")
	_box(Vector3(x,1.47,-.263),Vector3(1.59,.065,.74),"steel")
	_box(Vector3(x,1.426,.093),Vector3(1.57,.028,.025),"metal")
	for i in 2:
		var c := x + (-.375 if i==0 else .375)
		_box(Vector3(c,.817,.068),Vector3(.73,1.14,.021),"gray")
		_box(Vector3(c,.817,.082),Vector3(.695,1.098,.012),"cabinet")
		var hinge := c+(-.33 if i==0 else .33)
		for h: float in [.42,.84,1.20]:
			_box(Vector3(hinge,h,.106),Vector3(.042,.092,.038),"metal")
		var latch := c+(.245 if i==0 else -.245)
		_box(Vector3(latch,.826,.102),Vector3(.086,.134,.024),"black")
		_box(Vector3(latch+.014,.832,.125),Vector3(.046,.082,.025),"metal")
	for row in 7:
		_box(Vector3(x-.375,.413+row*.027,.093),Vector3(.44,.015,.015),"black")
		_box(Vector3(x-.375,.420+row*.027,.103),Vector3(.455,.007,.014),"metal")
	# Asset tag is an original three-part decorative label, no brand/logo or official instruction.
	_box(Vector3(x+.374,1.172,.096),Vector3(.326,.118,.009),"black")
	_box(Vector3(x+.374,1.172,.102),Vector3(.309,.100,.006),"plate")
	for y: float in [1.146,1.166,1.186]:
		_box(Vector3(x+.374,y,.107),Vector3(.193,.004,.003),"black")
	# Conduits enter a low service trunk inside the reserved equipment footprint.
	for k in 3:
		var x2 := x+ .36 + .12*k
		_pipe(Vector3(x2,.119,-.44),Vector3(x2,.43,-.44),.034,"metal")
		_box(Vector3(x2,.341,-.44), Vector3(.081,.045,.082),"black")

func _service_pedestal() -> void:
	var c := Vector3(.36,.046,-.16)
	_box(c+Vector3(0.,.032,0.),Vector3(.35,.063,.39),"gray")
	_pipe(c+Vector3(0.,.06,0.),c+Vector3(0.,.70,0.),.10,"steel")
	_box(c+Vector3(0.,.638,0.),Vector3(.31,.21,.30),"cabinet")
	_box(c+Vector3(0.,.745,0.),Vector3(.34,.035,.32),"metal")
	_box(c+Vector3(0.,.681,.157),Vector3(.206,.103,.012),"black")
	for x: float in [-.06, .06]:
		_pipe(c+Vector3(x,.68,.167),c+Vector3(x,.68,.18),.035,"metal")
	# Stowed cable loop (no trip hazard across walking areas).
	for turn in 3:
		var center := c+Vector3(.0,.36,.114+turn*.019)
		for k in 16:
			var a := TAU*k/16.0
			var b := TAU*(k+1)/16.0
			var v := Vector3(cos(a)*.102,sin(a)*.096,.0)
			var w := Vector3(cos(b)*.102,sin(b)*.096,.0)
			_pipe(center+v,center+w,.010,"black",6)
	_box(c+Vector3(.015,.437,.125),Vector3(.07,.027,.10),"metal")

func _storage_crate() -> void:
	var c := Vector3(1.24,.046,-.07)
	for x: float in [-.29,0.,.29]:
		_box(c+Vector3(x,.038,0.),Vector3(.088,.074,.84),"dust")
	for z: float in [-.34,-.17,0.,.17,.34]:
		_box(c+Vector3(0.,.089,z),Vector3(.84,.033,.125),"dust")
	_box(c+Vector3(0.,.324,0.),Vector3(.75,.439,.729),"gray")
	_box(c+Vector3(0.,.558,0.),Vector3(.802,.04,.765),"steel")
	for x: float in [-.347,.347]:
		for z: float in [-.332,.332]:
			_box(c+Vector3(x,.328,z),Vector3(.062,.442,.064),"metal")
	for y: float in [.18,.28,.38,.48]:
		_box(c+Vector3(0.,y,.372),Vector3(.694,.021,.017),"black")
	for x: float in [-.24,.24]:
		_box(c+Vector3(x,.583,0.),Vector3(.042,.011,.765),"black")
		_box(c+Vector3(x,.349,.397),Vector3(.042,.479,.012),"black")
		_box(c+Vector3(x,.459,.410),Vector3(.05,.067,.019),"metal")
	_box(c+Vector3(0.,.442,.389),Vector3(.187,.079,.009),"plate")

func _box(center: Vector3,size: Vector3,finish: String) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add_mesh(m, Transform3D(Basis.IDENTITY,center),finish)

func _pipe(from: Vector3,to: Vector3,radius: float,finish: String,corners: int=10) -> void:
	var length := from.distance_to(to)
	var by := (to-from)/length
	var bx := by.cross(Vector3.BACK)
	if bx.length_squared() < .01:
		bx = by.cross(Vector3.RIGHT)
	bx = bx.normalized()
	var bz := bx.cross(by).normalized()
	var m := CylinderMesh.new()
	m.top_radius=radius
	m.bottom_radius=radius
	m.height=length
	m.radial_segments=corners
	m.rings=0
	_add_mesh(m,Transform3D(Basis(bx,by,bz),(from+to)*.5),finish)

func _add_mesh(mesh: PrimitiveMesh,t: Transform3D, finish: String) -> void:
	if not batches.has(finish):
		var new_batch := SurfaceTool.new()
		new_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[finish] = new_batch
	var st: SurfaceTool = batches[finish]
	var a := mesh.get_mesh_arrays()
	for i: int in a[Mesh.ARRAY_INDEX]:
		var pos := t * Vector3(a[Mesh.ARRAY_VERTEX][i])
		var normal := (t.basis * Vector3(a[Mesh.ARRAY_NORMAL][i])).normalized()
		st.set_normal(normal)
		st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
		st.add_vertex(pos)
