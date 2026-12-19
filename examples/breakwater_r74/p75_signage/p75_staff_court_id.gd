extends Node3D
## Exterior inspection plate. It fits inside the existing closed guard body,
## adds no shape, post, electronics, directions or suggestion of open access.
@export var host_body := NodePath("../R74Terrain/P75DriveHold")
const HOST_CENTRE_RESERVE := Rect2(-58.,138.,4.,3.)
var installed := false
var plate: Node3D
var host_shape: CollisionShape3D
var panel_local_bounds := AABB()

func _ready() -> void:
	_fit.call_deferred()

func _fit() -> void:
	if host_body.is_empty():
		return
	var host := get_node_or_null(host_body) as StaticBody3D
	if host == null or (host.collision_layer & 1) == 0:
		return
	if not HOST_CENTRE_RESERVE.has_point(Vector2(host.global_position.x,host.global_position.z)):
		return
	var hosts := host.find_children("*","CollisionShape3D",false,false)
	if hosts.size()!=1:
		return
	host_shape=hosts[0] as CollisionShape3D
	if not host_shape.shape is BoxShape3D or host_shape.disabled:
		return
	var size := (host_shape.shape as BoxShape3D).size
	# Guard local +X is tangent to the welded rail. The exterior reading side
	# can be chosen for the host face without changing the volume budget.
	if size.x < 1.25 or size.y < .85 or size.z < .10:
		return
	plate=Node3D.new()
	plate.name="StaffCourtInspectionPlate"
	add_child(plate)
	plate.global_transform=host_shape.global_transform
	if plate.global_basis.z.dot(Vector3.BACK)<0.:
		plate.rotate_object_local(Vector3.UP,PI)
	plate.translate(Vector3(0., minf(size.y*.16,size.y*.5-.165),size.z*.5-.029))
	_box("FoldedEdge",Vector3.ZERO,Vector3(.58,.262,.034),Color("#26373a"),.48)
	_box("EnamelPanel",Vector3(0,0,.018),Vector3(.556,.237,.009),Color("#334649"),.70)
	_box("OxideIDBand",Vector3(-.249,0,.023),Vector3(.049,.223,.004),Color("#b88b50"),.77)
	for x in [-.26,.263]:
		for y in [-.098,.098]:
			_box("Rivet",Vector3(x,y,.024),Vector3(.01,.01,.005),Color("#a8ada2"),.51)
	_text("CourtIdentity","P75  STAFF COURT",Vector3(.018,.041,.027),25)
	_text("BoundaryStatus","ACCESS HELD",Vector3(.018,-.036,.027),19)
	for m: MeshInstance3D in plate.find_children("*","MeshInstance3D",true,false):
		var bb := host_shape.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		panel_local_bounds=bb if panel_local_bounds.is_equal_approx(AABB()) else panel_local_bounds.merge(bb)
	if not AABB(-size*.5,size).grow(.0001).encloses(panel_local_bounds):
		plate.queue_free()
		return
	installed=true

func _box(id:String,p:Vector3,size:Vector3,tint:Color,roughness:float) -> void:
	var m:=MeshInstance3D.new()
	m.name=id
	var material:=StandardMaterial3D.new()
	material.albedo_color=tint
	material.roughness=roughness
	material.metallic=.28
	var box:=BoxMesh.new()
	box.size=size
	box.material=material
	m.mesh=box
	plate.add_child(m,true)
	m.position=p

func _text(id:String,v:String,p:Vector3,points:int) -> void:
	var label:=Label3D.new()
	label.name=id
	label.text=v
	label.position=p
	label.font_size=points
	label.pixel_size=.0012
	label.modulate=Color("#e5e6dc")
	label.outline_size=0
	label.double_sided=false
	plate.add_child(label)
