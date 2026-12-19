extends Node3D
## Dressing stays wholly within the pre-existing protected workshop blockers.
@export var workshop_path: NodePath = NodePath("../WorkshopDressing")
const HOSTS := ["north_bench", "pallet_repair", "west_tool_lockers", "salvage_cage_01"]
const HOST_SIZES := [Vector3(3.2,1.15,1.2), Vector3(3.65,1.48,1.38), Vector3(2.6,1.8,1.15), Vector3(2.88,1.58,2.2)]
const BLACK := Color("#292e29")
const GREY := Color("#646760")
const OCHRE := Color("#ba8a4f")
const BLUE := Color("#425c65")
const WOOD := Color("#695746")
const ZINC := Color("#838b84")
var palette: Dictionary
var installed := false

func _ready() -> void:
	var workshop := get_node_or_null(workshop_path)
	if workshop == null:
		return
	var hosts: Array[Node3D] = []
	for id in HOSTS:
		var body := workshop.get_node_or_null(id) as StaticBody3D
		if body == null or not body.has_meta("survey_rect_xz"):
			return
		var shape := _host_box(body)
		if shape == null:
			return
		var box := shape.shape as BoxShape3D
		if box == null or not box.size.is_equal_approx(HOST_SIZES[hosts.size()]) or not shape.position.is_equal_approx(Vector3(0, box.size.y * 0.5, 0)):
			return
		hosts.append(body)
	for i in hosts.size():
		var holder := Node3D.new()
		holder.name = HOSTS[i] + "_fitout"
		holder.set_meta("host_name", HOSTS[i])
		add_child(holder)
		holder.global_transform = hosts[i].global_transform
		match i:
			0: _bench(holder, false)
			1: _bench(holder, true)
			2: _locker(holder)
			3: _cage(holder)
	installed = true

static func _host_box(host: StaticBody3D) -> CollisionShape3D:
	for child in host.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			return child
	return null

func _finish(tint: Color, metallic: float) -> Material:
	var key := [tint, metallic]
	if not palette.has(key):
		var finish := StandardMaterial3D.new()
		finish.albedo_color = tint
		finish.metallic = metallic
		finish.roughness = .76 if metallic != 0.0 else .89
		palette[key] = finish
	return palette[key]

func _mesh(parent: Node3D, label: String, geometry: PrimitiveMesh, point: Vector3, tint: Color, metallic: float, rot: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = geometry
	node.material_override = _finish(tint, metallic)
	node.position = point
	node.rotation = rot
	parent.add_child(node)

func _box(parent: Node3D, label: String, point: Vector3, size: Vector3, tint: Color, metallic := .0, turn := .0) -> void:
	var geometry := BoxMesh.new()
	geometry.size = size
	_mesh(parent, label, geometry, point, tint, metallic, Vector3(0,turn,0))

func _cylinder(parent: Node3D, label: String, point: Vector3, radius: float, height: float, tint: Color, rot := Vector3.ZERO) -> void:
	var geometry := CylinderMesh.new()
	geometry.top_radius = radius
	geometry.bottom_radius = radius
	geometry.height = height
	geometry.radial_segments = 16
	geometry.rings = 0
	_mesh(parent, label, geometry, point, tint, .44, rot)

func _bench(parent: Node3D, repair: bool) -> void:
	var top := 1.1861 if repair else .932
	# Vise is bolted to the bench; repair offcuts sit on a contained tray.
	var x := -.87 if repair else -1.06
	_cylinder(parent, "ViseSwivel", Vector3(x,top+.027,.12), .147,.054, GREY)
	_box(parent,"ViseBody",Vector3(x,top+.089,.12),Vector3(.225,.091,.24),BLUE,.5)
	_box(parent,"FixedJaw",Vector3(x,top+.156,.033),Vector3(.217,.099,.065),GREY,.65)
	_box(parent,"TravellingJaw",Vector3(x,top+.156,.193),Vector3(.215,.099,.071),GREY,.65)
	_cylinder(parent,"LeadScrew",Vector3(x,top+.081,.263),.018,.155,ZINC,Vector3(PI/2,0,0))
	_cylinder(parent,"SlideHandle",Vector3(x,top+.08,.34),.011,.235,ZINC,Vector3(0,0,PI/2))
	var tray := Vector3(.84,top+.010,-.22)
	_box(parent,"PartsTrayBase",tray,Vector3(.64,.02,.33),BLACK,.22)
	for i in 2:
		var side := -1.0+2.0*i
		_box(parent,"TrayEnd%d"%i,tray+Vector3(side*.316,.035,0),Vector3(.017,.071,.33),GREY,.44)
		_box(parent,"TraySide%d"%i,tray+Vector3(0,.035,side*.154),Vector3(.64,.071,.017),GREY,.44)
	for i in 5:
		var offset := Vector3(-.194+float(i)*.093,.045,-.04+float(i%2)*.081)
		if repair:
			_box(parent,"TimberOffcut_%d"%i,tray+offset,Vector3(.065,.058,.164),WOOD,0.0,.12+.118*i)
		else:
			_cylinder(parent,"RetainerPins_%d"%i,tray+offset,.016,.16,ZINC,Vector3(.5*PI,0,0))
	_box(parent,"BenchDrawerFace",Vector3(-.24,top-.16,.527 if repair else .441),Vector3(.68,.173,.043),BLUE,.3)
	_box(parent,"RecessedPull",Vector3(-.24,top-.165,.554 if repair else .466),Vector3(.165,.035,.025),BLACK,.24)

func _locker(parent: Node3D) -> void:
	for i in 3:
		var x := float(i-1)*2.6*.26
		_box(parent,"LockerAssetPlate_%d"%i,Vector3(x+.124,1.43,.548),Vector3(.148,.084,.012),OCHRE,.27)
		for j in 4:
			var y := .27+j*.038
			_box(parent,"PressedVent_%d_%d"%[i,j],Vector3(x,y,.548),Vector3(.229,.018,.012),BLACK,.22)
		for j in 2:
			_box(parent,"Hinge_%d_%d"%[i,j],Vector3(x-.278,.39+.89*j,.537),Vector3(.037,.094,.021),GREY,.5)

func _cage(parent: Node3D) -> void:
	for i in 7:
		var x := -.78+i*.26
		_cylinder(parent,"RetainedStock_%d"%i,Vector3(x,.728+.09*(i%2),.02),.075,1.57,GREY,Vector3(.5*PI,0,0))
	_box(parent,"StockStop",Vector3(0,.51,.867),Vector3(2.42,.057,.11),BLUE,.44)
	_box(parent,"CageWarningPlate",Vector3(-.92,1.23,1.03),Vector3(.43,.16,.024),OCHRE,.25)
