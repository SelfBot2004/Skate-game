extends Node3D
## Wall equipment only, no doors, external electrical network or route changes.
const CONDENSER := preload("res://art/bd04/premade_shared/exterior-aircon-unit-lod.glb")
const LUMINAIRE := preload("res://art/bd04/premade_shared/security-light-lod.glb")
# Absolute coordinates witness the intended surveyed host and face; the local
# horizontal offset accommodates either side of the authored wall's basis.
const RULES := [
	["B03","east",Vector2(-153.,-84.),2.34,"StaffCanteenCondenser",CONDENSER],
	["B03","east",Vector2(-153.,-78.5),2.34,"StaffChangingCondenser",CONDENSER],
	["B03","east",Vector2(-153.,-72.),3.28,"StaffServiceWallLight",LUMINAIRE],
	["B04","north",Vector2(-185.,-57.),1.90,"DriverDispatchCondenser",CONDENSER],
	["B04","south",Vector2(-168.,-42.),2.77,"DriverForecourtWallLight",LUMINAIRE],
	["B15","west",Vector2(-193.,-11.),2.18,"InductionClassroomCondenser",CONDENSER],
	["B15","south",Vector2(-168.,7.),3.05,"InductionApproachWallLight",LUMINAIRE],
]

var installed := false
var assemblies: Array[StaticBody3D] = []
var source_count: Dictionary = {}

func _ready() -> void:
	_build.call_deferred()

func _build() -> void:
	if installed or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var arch:=get_parent().get_node_or_null("R71Architecture")
	if arch==null:
		return
	for spec:Array in RULES:
		var host:=arch.get_node_or_null(str(spec[0])) as Node3D
		if host==null or not host.has_meta("source_record"):
			_rollback()
			return
		var wall:=host.get_node_or_null(str(spec[1])) as Node3D
		if wall==null or not _place(host,wall,spec):
			_rollback()
			return
	installed = assemblies.size()==RULES.size()

func _rollback() -> void:
	for prop in assemblies:prop.free()
	assemblies.clear()
	source_count.clear()

func _place(host:Node3D,wall:Node3D,spec:Array) -> bool:
	var record:Dictionary=host.get_meta("source_record")
	var plan_point:Vector2=spec[2]
	var local_at:=wall.to_local(Vector3(plan_point.x,host.global_position.y,plan_point.y))
	var asset:Node3D=(spec[5] as PackedScene).instantiate()
	var aabb:=_bounds(asset)
	var extent:=float(record.bounds[2]-record.bounds[0])*.5 if wall.name in [&"north",&"south"] else float(record.bounds[3]-record.bounds[1])*.5
	var y:float=spec[3]
	if absf(local_at.z)>.002 or absf(local_at.x)+aabb.size.x*.5+.55>=extent 			or y<1.8 or y+aabb.size.y+.22>=float(record.roof.eaves_height_m) or not aabb.has_volume():
		asset.free()
		return false
	var pivot:=wall.to_global(Vector3(local_at.x,y,0.))
	var place:=StaticBody3D.new()
	place.name=spec[4]
	place.collision_layer=1
	place.collision_mask=0
	place.set_meta("host_id",str(spec[0]))
	place.set_meta("host_face",str(spec[1]))
	place.set_meta("back_face_world",pivot)
	add_child(place)
	place.global_transform=Transform3D(wall.global_basis,pivot)
	asset.name="PremadeWallEquipment"
	place.add_child(asset)
	asset.position=Vector3(-aabb.get_center().x,-aabb.position.y,-aabb.position.z+.040)
	var solid:=CollisionShape3D.new()
	solid.name="EquipmentEnvelope"
	var box:=BoxShape3D.new()
	box.size=aabb.size
	solid.shape=box
	solid.position=asset.position+aabb.get_center()
	place.add_child(solid)
	var bracket:=MeshInstance3D.new()
	bracket.name="WallBackingPlate"
	var plate:=BoxMesh.new()
	plate.size=Vector3(minf(.72,aabb.size.x*.72),minf(.46,aabb.size.y*.72),.065)
	bracket.mesh=plate
	var coating:=StandardMaterial3D.new()
	coating.albedo_color=Color("#464f4c")
	coating.roughness=.80
	bracket.material_override=coating
	place.add_child(bracket)
	bracket.position=Vector3(0.,aabb.size.y*.53,.018)
	if spec[5]==LUMINAIRE:
		var beam:=SpotLight3D.new()
		beam.name="LocalWelfareSafetyBeam"
		beam.position=Vector3(0.,aabb.size.y*.36,aabb.size.z*.57+.055)
		beam.rotation.x=-2.03
		beam.light_color=Color("#ffe6b8")
		beam.light_energy=.32
		beam.spot_range=4.7
		beam.spot_angle=43.
		beam.shadow_enabled=false
		place.add_child(beam)
	assemblies.append(place)
	source_count[asset.scene_file_path]=source_count.get(asset.scene_file_path,0)+1
	return true

static func _bounds(root:Node3D) -> AABB:
	var out:=AABB()
	for mesh:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var full:=Transform3D.IDENTITY
		var n:Node3D=mesh
		while n!=root:
			full=n.transform*full
			n=n.get_parent()
		var box:=full*mesh.get_aabb()
		out=out.merge(box) if out.has_volume() else box
	return out
