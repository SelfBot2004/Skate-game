extends Node3D
## Original thin, wall-mounted hardware. Nothing opens or modifies the old wall.
const WALL_CENTER := Vector3(-193.5, .874, 151.)
const MATS := {
	"paint": "#536264",
	"recess": "#242d2c",
	"galv": "#a0a6a1",
	"face": "#243d40",
	"bearing": "#ae9b6d",
}
var installed := false
var _surfaces: Dictionary = {}

func _ready() -> void:
	_fit.call_deferred()

func _fit() -> void:
	var owner_site := get_parent()
	var wall := owner_site.get_node_or_null("R71Architecture/B10/north") as Node3D
	if wall == null or not wall.global_position.is_equal_approx(WALL_CENTER):
		return
	if not wall.global_basis.z.is_equal_approx(Vector3(0.,0.,-1.)):
		return
	# Existing north wall has no door or transaction opening. Keep service
	# details grouped along the western half, away from eastern ACC-B10.
	var vent := _kit("ExtractLouvre",Vector3(-198.8,3.145,151.))
	_box("recess",Vector3(0.,0.,-.010),Vector3(.51,.33,.028))
	for x in [-.242,.242]:
		_box("galv",Vector3(x,0.,-.028),Vector3(.024,.334,.022))
	for y in [-.151,.151]:
		_box("galv",Vector3(0.,y,-.028),Vector3(.478,.028,.024))
	for i in 6:
		_box("paint",Vector3(0.,-.104+i*.042,-.028),Vector3(.449,.026,.022),-.26)
	_mounts(.223,.130,-.039)
	_finish(vent)

	var panel := _kit("SealedServiceAccess",Vector3(-199.55,2.076,151.))
	_box("recess",Vector3(0.,0.,-.008),Vector3(.304,.405,.025))
	_box("paint",Vector3(0.,0.,-.026),Vector3(.270,.372,.022))
	for y in [-.126,.126]:
		_box("galv",Vector3(-.129,y,-.024),Vector3(.030,.037,.027))
	_box("bearing",Vector3(.099,-.018,-.037),Vector3(.025,.049,.010))
	_mounts(.119,.163,-.038)
	_finish(panel)

	var plate := _kit("MaintenanceAssetPlate",Vector3(-199.02,2.303,151.))
	_box("galv",Vector3(0.,0.,-.008),Vector3(.254,.112,.023))
	_box("face",Vector3(0.,0.,-.019),Vector3(.233,.092,.012))
	_box("bearing",Vector3(0.,.037,-.025),Vector3(.219,.009,.006))
	_mounts(.105,.031,-.026)
	_finish(plate)
	var label := Label3D.new()
	label.name="AssetID"
	label.position=Vector3(0.,-.005,-.032)
	label.rotation.y=PI
	label.double_sided=false
	label.pixel_size=.00045
	label.font_size=38
	label.outline_size=0
	label.text="B10  /  F-01"
	label.modulate=Color("#e2e4d8")
	plate.add_child(label)
	installed=true

func _kit(tag:String,origin:Vector3) -> Node3D:
	var node := Node3D.new()
	node.name=tag
	add_child(node)
	node.global_position=origin
	_surfaces.clear()
	return node

func _box(key:String,at:Vector3,sz:Vector3,tilt:=0.) -> void:
	if not _surfaces.has(key):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color(MATS[key])
		mat.metallic=.58 if key=="galv" else .22
		mat.roughness=.72
		batch.set_material(mat)
		_surfaces[key]=batch
	var mesh := BoxMesh.new()
	mesh.size=sz
	var batch:SurfaceTool=_surfaces[key]
	batch.append_from(mesh,0,Transform3D(Basis(Vector3.RIGHT,tilt),at))

func _mounts(dx:float,dy:float,z:float) -> void:
	for x in [-dx,dx]:
		for y in [-dy,dy]:
			_box("galv",Vector3(x,y,z),Vector3(.011,.011,.007),.32)

func _finish(node:Node3D) -> void:
	var mesh := ArrayMesh.new()
	for batch:SurfaceTool in _surfaces.values():
		batch.commit(mesh)
	var draw := MeshInstance3D.new()
	draw.name="NativeFabrication"
	draw.mesh=mesh
	node.add_child(draw)
