extends "res://art/bd04/freight/LU02FreightPadPreview.gd"
## The same closed fencing and despatch fittings on sampled native ground.
## This restricted object contains neither a floor nor a level-transition claim.
const Returns := preload("res://art/bd04/freight/despatch/dispatch_dressing.gd")
var terrain: Node3D
var installed := false

func _ready() -> void:
	terrain = get_node_or_null("../R74Terrain")
	if terrain == null or not terrain.get("lu02_installed"): return
	super._ready()
	var art := get_node("FreightYardDressing")
	for id in ["LashingBarRack","TwistlockBin","ReeferPlugGantry"]:
		place_on_grade(art.get_node(id),false)
	for mark in art.get_node("EquipmentMarkings").get_children():
		place_on_grade(mark,true)
	var transfers := Node3D.new()
	transfers.name = "DispatchDressing"
	transfers.set_script(Returns)
	add_child(transfers)
	for item in transfers.get_children():
		place_on_grade(item,item.name != "ReturnStack1" and item.name != "ReturnStack2" and item.name != "ReturnStack3")
	for id in ["StaffGateInterior","StaffGateExternalTieInUnverified"]:
		place_on_grade(get_node(id),false)
	installed = true

func panel(label: String, pos: Vector3, size: Vector3, mat: Material = null) -> StaticBody3D:
	# No legacy 14x10 slab; the combined single owner already provides it.
	if label == "PreviewFloor": return null
	return super.panel(label,pos,size,mat)

func run_fence(label: String, pos: Vector3, span: float, east_west_normal: bool, mat: Material) -> void:
	super.run_fence(label,pos,span,east_west_normal,mat)
	var body := get_node(label) as StaticBody3D
	var delta := Vector3.BACK if east_west_normal else Vector3.RIGHT
	var floor_offset := INF
	for i in range(11):
		var p := to_global(pos+delta*span*lerpf(-.5,.5,float(i)/10.))
		floor_offset = minf(floor_offset,terrain.lu02_height_at(Vector2(p.x,p.z))-global_position.y)
	body.position.y += floor_offset-.004

func place_on_grade(n: Node3D, conform: bool) -> void:
	var p := n.global_position
	var q := Vector2(p.x,p.z)
	var h:float = terrain.lu02_height_at(q)
	n.global_position.y = p.y+h-global_position.y
	if conform:
		# Preserve authored yaw/mounting plane while tilting with local grade.
		var dx:float = (terrain.lu02_height_at(q+Vector2(.08,0))-terrain.lu02_height_at(q-Vector2(.08,0)))/.16
		var dz:float = (terrain.lu02_height_at(q+Vector2(0,.08))-terrain.lu02_height_at(q-Vector2(0,.08)))/.16
		var normal := Vector3(-dx,1,-dz).normalized()
		n.global_basis = Basis(Quaternion(Vector3.UP,normal))*n.global_basis
