extends Node3D
## B24 workshop south service pocket. No playable entrance or drive lane.
const Welding := preload("res://art/bd04/workshop_b24/portable_welding_cart_review.glb")
const Storage := preload("res://art/bd04/premade_shared/industrial-storage-cart-lod.glb")
const Crate := preload("res://art/bd04/premade_shared/plastic-crate-01-lod.glb")
const Pallet := preload("res://art/bd04/freight/despatch/wooden-pallet.glb")
const PLAN_PATH := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const B24_WALL_BOUND := 37.
const EGRESS_DEPTH := 2.5
const ACTIONS := [
	["MobileWeldingCart", Welding, Vector2(8.85,32.67),-.21,AABB(Vector3(-.422702,-.001897,-.387234),Vector3(.83829,1.563171,.654905))],
	["BenchStorageCart", Storage, Vector2(12.1,32.05),.1,AABB(Vector3(-.801675,.002320,-.551373),Vector3(1.60335,1.377386,1.102746))],
	["PartsCrateFull", Crate, Vector2(15.,32.33),.09,AABB(Vector3(-.149001,0.,-.204003),Vector3(.298002,.264170,.408006))],
	["PartsCrateReturn", Crate, Vector2(15.53,32.09),-.29,AABB(Vector3(-.149001,0.,-.204003),Vector3(.298002,.264170,.408006))],
	["PartsCrateReserve", Crate, Vector2(16.05,32.26),1.05,AABB(Vector3(-.149001,0.,-.204003),Vector3(.298002,.264170,.408006))],
	["SpareShopPallet", Pallet, Vector2(18.1,31.84),-.16,AABB(Vector3(-.6,-.002402,-.400025),Vector3(1.2,.151470,.800050))],
]
var installed: Array[Dictionary]=[]
var ready_for_review := false

func _ready() -> void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY):return
	var terrain:=get_node_or_null("../R74Terrain")
	var basin:=get_node_or_null("../N04BasinHolds")
	if terrain==null or basin==null or not expected_plan():return
	for tick in 3:await get_tree().physics_frame
	if not terrain.get("n04_installed") or not basin.get("closed_ready"):return
	var all_proposals:Array[Dictionary]=[]
	for row in ACTIONS:
		var area:AABB=row[4]
		var p:Vector2=row[2]
		var yaw:float=row[3]
		var center:=area.get_center()
		var samples: PackedVector2Array=[]
		var lowest:=INF
		var highest:=-INF
		for x:float in [-1.,0.,1.]:
			for z:float in [-1.,0.,1.]:
				var local:=Vector2(center.x+x*area.size.x*.5,center.z+z*area.size.z*.5)
				var xy:=p+local.rotated(-yaw)
				if xy.y>=B24_WALL_BOUND-EGRESS_DEPTH:return
				var hit:=ground(xy)
				if hit.is_empty() or str(hit.collider.name)!="MacroFormationCollision":return
				samples.append(xy)
				lowest=minf(lowest,hit.position.y)
				highest=maxf(highest,hit.position.y)
		if highest-lowest>.040:return
		all_proposals.append({"row":row,"samples":samples,"low":lowest,"high":highest})
	for proposal in all_proposals:
		var row:Array=proposal.row
		var pos:Vector2=row[2]
		var bounds:AABB=row[4]
		var owner:=StaticBody3D.new()
		owner.name=row[0]
		owner.position=Vector3(pos.x,float(proposal.high)-bounds.position.y,pos.y)
		owner.rotation.y=row[3]
		owner.collision_mask=0
		owner.set_meta("held_workshop_service_stock",true)
		var asset:Node3D=row[1].instantiate()
		asset.name="PremadeVisual"
		owner.add_child(asset)
		var collision:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=bounds.size
		collision.shape=box
		collision.position=bounds.get_center()
		owner.add_child(collision)
		add_child(owner)
		installed.append({"name":owner.name,"samples":proposal.samples,"low":proposal.low,"high":proposal.high})
	ready_for_review=installed.size()==ACTIONS.size()

func expected_plan() -> bool:
	var p:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN_PATH))
	if not p is Dictionary:return false
	for source:Dictionary in p.get("items",[]):
		if source.id=="B24":
			var q:Array=source.bounds
			return q.size()==4 and Vector4(float(q[0]),float(q[1]),float(q[2]),float(q[3]))==Vector4(1.,37.,27.,68.)
	return false

func ground(xy:Vector2) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(xy.x,5.,xy.y),Vector3(xy.x,-5.,xy.y),1))
