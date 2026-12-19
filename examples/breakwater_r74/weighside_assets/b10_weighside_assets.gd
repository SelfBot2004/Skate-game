extends Node3D
## B10 property dressing only. All footprints are outside B10, Y08,
## ACC-B10, the physical lane and existing closure props.
const CART := preload("res://art/bd04/premade_shared/industrial-storage-cart-lod.glb")
const CRATE := preload("res://art/bd04/premade_shared/plastic-crate-01-lod.glb")
const CARTON := preload("res://art/bd04/premade_shared/cardboard-box-01-lod.glb")

const AREAS := {
	"WestInspectionStowage": Rect2(-205.60,157.90,2.90,4.90),
	"EastRecordsTransfer": Rect2(-184.50,159.,3.,3.25),
	"RearConsumablesPocket": Rect2(-198.,163.50,11.,2.),
}
var installed := false
var terrain: Node
var placement_count := 0

func _ready() -> void:
	_build.call_deferred()

func _build() -> void:
	if installed or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	terrain = get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.has_method("macro_y"):
		return
	var rows: Dictionary = {
		"WestInspectionStowage":[
			["ParkedInspectionCart",CART,Vector2(-204.190,160.920),1.50],
			["OutboundInspectionTote",CRATE,Vector2(-204.470,159.360),.22],
			["ReturnInspectionTote",CRATE,Vector2(-203.990,159.470),-.12],
		],
		"EastRecordsTransfer":[
			["TransferRecordsA",CARTON,Vector2(-183.930,160.160),.075],
			["TransferRecordsB",CARTON,Vector2(-183.290,160.330),-.14],
			["StationeryTransitTote",CRATE,Vector2(-182.690,160.880),.25],
		],
		"RearConsumablesPocket":[
			["ShelteredConsumablesBox",CARTON,Vector2(-195.730,164.460),.12],
			["ShelteredConsumablesTote",CRATE,Vector2(-196.370,164.520),-.05],
		],
	}
	var groups: Array[Node3D] = []
	for key:String in rows:
		var g:=Node3D.new()
		g.name=key
		groups.append(g)
		for spec:Array in rows[key]:
			if not _mount(g,AREAS[key],spec):
				for node:Node3D in groups:node.free()
				placement_count=0
				return
	for g:Node3D in groups:add_child(g)
	installed = placement_count==8

func _mount(group:Node3D,safe_zone:Rect2,spec:Array) -> bool:
	var instance:Node3D=(spec[1] as PackedScene).instantiate()
	var shape:=_bounds(instance)
	var yaw:=Basis(Vector3.UP,float(spec[3]))
	var at:Vector2=spec[2]
	var rotated := Transform3D(yaw,Vector3.ZERO)*shape
	var xy := at+Vector2(rotated.position.x,rotated.position.z)
	var cover := Rect2(xy,Vector2(rotated.size.x,rotated.size.z))
	if not shape.has_volume() or not safe_zone.encloses(cover.grow(.025)):
		instance.free()
		return false
	var y:float=terrain.call("macro_y",at)
	if not is_finite(y):
		instance.free()
		return false
	var object:=StaticBody3D.new()
	object.name=spec[0]
	object.collision_layer=1
	object.collision_mask=0
	group.add_child(object)
	object.transform = Transform3D(yaw,Vector3(at.x,y-shape.position.y-.006,at.y))
	instance.name="OriginalAssetLOD"
	object.add_child(instance)
	var solid:=CollisionShape3D.new()
	var block:=BoxShape3D.new()
	block.size=shape.size
	solid.shape=block
	solid.position=shape.get_center()
	object.add_child(solid)
	placement_count+=1
	return true

static func _bounds(root:Node3D) -> AABB:
	var all:=AABB()
	for mesh:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var transform:=Transform3D.IDENTITY
		var n:Node3D=mesh
		while n!=root:
			transform=n.transform*transform
			n=n.get_parent()
		var local:=transform*mesh.get_aabb()
		all=all.merge(local) if all.has_volume() else local
	return all
