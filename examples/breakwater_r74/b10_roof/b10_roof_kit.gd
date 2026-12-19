extends Node3D
## Original render-only fittings. No hydraulic, discharge, or access functionality.
@export var office_path := NodePath("../R71Architecture/B10")
var installed := false
var piece_count := 0
var _office: Node3D
var _base := 0.0
var _rise := 0.0
var _steel: StandardMaterial3D
var _bright: StandardMaterial3D
var _dark: StandardMaterial3D
var _oxidized: StandardMaterial3D
var _roof: StandardMaterial3D
var _fastener: StandardMaterial3D

func _ready() -> void:
	_office = get_node_or_null(office_path) as Node3D
	if _office == null or not _office.has_meta("source_record"):
		return
	var row: Dictionary = _office.get_meta("source_record")
	var roof_row: Dictionary = row.get("roof", {})
	var envelope := _office.get_node_or_null("RoofEnvelope") as MeshInstance3D
	if row.get("id") != "B10" or row.get("bounds") != [-202.0,151.0,-185.0,163.0] or envelope == null:
		return
	if roof_row.get("roof_type") != "mono-pitch" or not is_zero_approx(envelope.rotation.y):
		return
	_base = float(roof_row.get("eaves_height_m",0))
	_rise = float(roof_row.get("roof_rise_m",0))
	if not is_equal_approx(_base,2.95) or not is_equal_approx(_rise,1.05):
		return
	global_transform = _office.global_transform
	_steel = _mat(Color("#545c5c"), .70, .52)
	_bright = _mat(Color("#7a8380"), .68, .49)
	_dark = _mat(Color("#363f42"), .50, .66)
	_oxidized = _mat(Color("#65584a"), .40, .79)
	_roof = _mat(Color("#4f6469"), .64, .60)
	_fastener = _mat(Color("#909690"), .73, .42)
	_build()
	installed = true

func _build() -> void:
	var roof_cladding := _group("FoldedCladding")
	for i in range(27):
		var x := -8.25 + .635 * i
		_beam(roof_cladding, "Crimp_%02d" % i,
			Vector3(x,_base+.021,-5.97),Vector3(x,_base+_rise+.021,5.97),.030,.040,
			_bright if i%7 == 0 else _roof)
	for side in [-1.0,1.0]:
		var verge := _group("WestVerge" if side < 0 else "EastVerge")
		var x: float = side * 8.505
		_beam(verge,"FoldedFlashing",Vector3(x,_base-.045,-6.05),Vector3(x,_base+_rise-.045,6.05),.105,.145,_steel)
		_beam(verge,"ReturnLip",Vector3(x+side*.058,_base-.107,-6.05),Vector3(x+side*.058,_base+_rise-.107,6.05),.025,.032,_dark)
		for i in range(12):
			var z := -5.5 + float(i)
			var y := _base+(_rise*(z+6.0)/12.0)-.033
			_pipe(verge,"StitchFastener",Vector3(x+side*.057,y,z),Vector3(x+side*.072,y,z),.010,_fastener,8)
	var fascia := _group("Fascias")
	_box(fascia,"NorthApron",Vector3(0,_base-.10,-6.02),Vector3(17.11,.21,.12),_steel)
	_box(fascia,"SouthApron",Vector3(0,_base+_rise-.13,6.025),Vector3(17.10,.27,.12),_steel)
	_box(fascia,"SouthSoffitReturn",Vector3(0,_base+_rise-.248,6.024),Vector3(17.10,.035,.14),_dark)
	var gutter := _group("NorthRainwater")
	# A distinct true open channel comprised of an inner flange, web and rolled front lip.
	_box(gutter,"OpenChannelSole",Vector3(0,_base-.21,-6.147),Vector3(17.18,.034,.205),_dark)
	_box(gutter,"InnerFlange",Vector3(0,_base-.15,-6.054),Vector3(17.18,.145,.025),_steel)
	_box(gutter,"FrontFlange",Vector3(0,_base-.15,-6.243),Vector3(17.18,.133,.030),_steel)
	_pipe(gutter,"RolledLeadingEdge",Vector3(-8.59,_base-.083,-6.253),Vector3(8.59,_base-.083,-6.253),.024,_bright,10)
	for side in [-1.0,1.0]:
		_box(gutter,"StopEnd",Vector3(side*8.594,_base-.155,-6.15),Vector3(.026,.153,.224),_steel)
	for i in range(18):
		var x := -8.08 + .95 * i
		_box(gutter,"FasciaHook",Vector3(x,_base-.247,-6.155),Vector3(.045,.040,.24),_bright if i%8 else _oxidized)
	for x in [-6.37,6.84]:
		_downpipe(gutter,float(x))

func _downpipe(parent: Node3D, x: float) -> void:
	var node := Node3D.new()
	node.name = "WestRainwaterStack" if x < 0.0 else "EastRainwaterStack"
	parent.add_child(node)
	node.position.x = x
	var start := Vector3(0,_base-.199,-6.165)
	var transition := Vector3(0,_base-.456,-6.106)
	var heel := Vector3(0,.29,-6.106)
	var cap := Vector3(0,.19,-6.139)
	_pipe(node,"OutletSpigot",start,transition,.048,_steel)
	_pipe(node,"RoundStack",transition,heel,.045,_steel)
	_pipe(node,"SealedShoe",heel,cap,.047,_dark)
	_pipe(node,"CappedEnd",cap,cap+Vector3(0,-.016,-.005),.052,_bright)
	for y in [.54,1.48,2.31]:
		_pipe(node,"SplitCollar",Vector3(0,y-.019,-6.106),Vector3(0,y+.019,-6.106),.055,_bright)
		_box(node,"CollarReturn",Vector3(0,y,-6.039),Vector3(.042,.034,.090),_steel)
		_box(node,"MasonrySaddle",Vector3(0,y,-6.003),Vector3(.13,.084,.022),_steel)
		for side in [-1.0,1.0]:
			_pipe(node,"MasonryFastener",Vector3(side*.043,y,-6.013),Vector3(side*.043,y,-6.027),.008,_fastener,8)
	for y in [.91,1.86]:
		_pipe(node,"SlipSocket",Vector3(0,y,-6.106),Vector3(0,y+.065,-6.106),.050,_dark)

func _group(id: String) -> Node3D:
	var node := Node3D.new()
	node.name = id
	add_child(node)
	return node

func _box(parent: Node3D, id: String, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent,id,at,mesh,material)

func _beam(parent: Node3D, id: String, a: Vector3, b: Vector3, w: float, depth: float, material: Material) -> void:
	var node := _box(parent,id,(a+b)*.5,Vector3(w,depth,(b-a).length()),material)
	node.rotation.x = -atan2(b.y-a.y,b.z-a.z)

func _pipe(parent: Node3D, id: String, a: Vector3, b: Vector3, r: float, material: Material, segments := 12) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = a.distance_to(b)
	mesh.radial_segments = segments
	mesh.rings = 0
	var node := _add(parent,id,(a+b)*.5,mesh,material)
	node.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func _add(parent: Node3D, id: String, at: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.position = at
	node.mesh = mesh
	node.material_override = material
	node.set_meta("original_render_only", true)
	parent.add_child(node,true)
	piece_count += 1
	return node

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
