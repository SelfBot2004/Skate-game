extends Node3D
## Staged maintenance equipment south of B23, not an access or stunt route.
## Positions apply only in the held Breakwater Docks district.
const Scaffold := preload("res://art/bd04/freight/scaffold/scaffolding-ground-bay.glb")
const Pallet := preload("res://art/bd04/freight/despatch/wooden-pallet.glb")
const Drums := preload("res://art/bd04/sketchfab/drum.glb")
const ToolChest := preload("res://art/bd04/workshop/metal_tool_chest_review.glb")
const PLAN := [
	["ScaffoldInspectionBay",Vector2(-61.25,39.1),-.08,1.,Vector2(1.37,1.35),.002028,Scaffold],
	["RepairStockPallet",Vector2(-65.05,39.42),.16,1.,Vector2(.6,.4),.002402,Pallet],
	["ToolChestForInspection",Vector2(-58.85,39.28),-.17,1.,Vector2(.3695,.210),-.000809,ToolChest],
	["FluidReturnsOnPallet",Vector2(-56.9,39.25),1.47,1.9,Vector2(.265875,.61),0.,Drums],
]
var installed: Array[Dictionary]=[]
var ready_for_review := false

func _ready() -> void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY): return
	var terrain:=get_node_or_null("../R74Terrain")
	var basin:=get_node_or_null("../N04BasinHolds")
	var workshop:=get_node_or_null("../R401CentralHolds")
	if terrain==null or basin==null:return
	for i in 3: await get_tree().physics_frame
	if not terrain.get("n04_installed") or not basin.get("closed_ready"):return
	if workshop!=null and (not terrain.get("r401_central_installed") or not workshop.get("closed_ready")):return
	var proposals: Array[Dictionary]=[]
	for entry in PLAN:
		var p:Vector2=entry[1]
		var yaw:float=entry[2]
		var r:Vector2=entry[4]*entry[3]
		var points: PackedVector2Array=[]
		var hs: Array[float]=[]
		for x:float in [-1.,0.,1.]:
			for z:float in [-1.,0.,1.]:
				var xy:=p+Vector2(r.x*x,r.y*z).rotated(-yaw)
				# Leave a 2.5m south face egress corridor along z41.5–44.
				if xy.y>=41.5: return
				var hit:=ground(xy)
				if hit.is_empty() or str(hit.collider.name)!="MacroFormationCollision":return
				points.append(xy)
				hs.append(hit.position.y)
		var lo:float=hs.min()
		var hi:float=hs.max()
		if hi-lo>.040:return
		proposals.append({"entry":entry,"probes":points,"lo":lo,"hi":hi})
	for proposal in proposals:
		var e:Array=proposal.entry
		var where:Vector2=e[1]
		var body:=StaticBody3D.new()
		body.name=e[0]
		body.position=Vector3(where.x,proposal.hi+float(e[5])*float(e[3]),where.y)
		body.rotation.y=e[2]
		body.collision_mask=0
		body.set_meta("closed_preview_equipment",true)
		var model:Node3D=e[6].instantiate()
		model.name="PremadeVisual"
		model.scale=Vector3.ONE*float(e[3])
		body.add_child(model)
		add_child(body)
		if e[6]==Scaffold:
			# A scaffold is visibly open: no invisible filled prism.
			for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				var proxy:=CollisionShape3D.new()
				proxy.shape=mesh.mesh.create_trimesh_shape()
				body.add_child(proxy)
				proxy.global_transform=mesh.global_transform
		else:
			# Stock occupies the pallet footprint. Keep one lightweight solid
			# proxy; no exposed fork-slot micro geometry in the collision path.
			var box:=BoxShape3D.new()
			var footprint:Vector2=e[4]*e[3]
			var height:float=.651836 if e[6]==ToolChest else .151469 if e[6]==Pallet else .383747*float(e[3])
			box.size=Vector3(2.*footprint.x,height,2.*footprint.y)
			var proxy:=CollisionShape3D.new()
			proxy.shape=box
			proxy.position.y=height*.5-float(e[5])*float(e[3])
			if e[6]==ToolChest:
				box.size=Vector3(.685389,height,.407154)
				proxy.position.x=-.026742
				proxy.position.z=.006154
			body.add_child(proxy)
		installed.append({"name":body.name,"samples":proposal.probes,"lower":proposal.lo,"upper":proposal.hi})
	ready_for_review=installed.size()==PLAN.size()

func ground(xy:Vector2) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(xy.x,4.,xy.y),Vector3(xy.x,-2.,xy.y),1))
