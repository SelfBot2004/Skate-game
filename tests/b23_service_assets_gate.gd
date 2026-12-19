extends SceneTree
## Compare the complete closed E06 preview with/without the service yard set.
const BASE := "res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn"
const DISTRICT := "res://examples/breakwater_r74/BreakwaterR74RecoveredThreeQA.tscn"
const SET := preload("res://examples/breakwater_r74/workshop_assets/B23ServiceAssets.tscn")
const WORKSHOP := "res://examples/breakwater_r74/workshop_assets/B23ServiceAssetsQA.tscn"
var errs: Array[String]=[]
func _initialize() -> void:
	test.call_deferred()

func check(ok:bool,msg:String) -> void:
	if not ok:errs.append(msg)

func hit(a:Vector3,b:Vector3,excluded:Array[RID]=[]) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,excluded))

func surface(p:Vector2,ex:Array[RID]=[]) -> Dictionary:
	return hit(Vector3(p.x,5.,p.y),Vector3(p.x,-5.,p.y),ex)

func describe(scene:Node3D) -> Dictionary:
	var n:Node=scene.get_node("R74Terrain")
	var caps:Dictionary={}
	for label:String in ["N04BasinHolds","R401CentralHolds","P03Holds","E01EastHolds","E05WestHolds"]:
		var layer:=scene.get_node_or_null(label)
		if layer==null:continue
		for c:Dictionary in layer.installed.values():
			caps[c.id]=c.footprint
	var y:Array=[]
	for i in 127:
		for u:float in [-5.1,-4.4,-3.1,-2.4,-1.3,0.,1.3,2.4,3.1,4.4,5.1]:
			var p:Vector2=n._r401_central_xz(10.5+.20*i,u) if n.has_method("_r401_central_xz") else Vector2(-30.+u,32.+.20*i)
			var h:=surface(p)
			y.append([str(h.collider.get_parent().name),h.position.y] if not h.is_empty() else [])
	for i in 61:
		for j in 5:
			var h:=surface(Vector2(-77.8+.54*i,41.61+.48*j))
			y.append([str(h.collider.get_parent().name),h.position.y] if not h.is_empty() else [])
	return {"caps":caps,"floor":y}

func test() -> void:
	var records:Array[Dictionary]=[]
	var assets:Array[Dictionary]=[]
	var district:bool="--district" in OS.get_cmdline_user_args()
	var packed:PackedScene=load(WORKSHOP)
	check(packed.can_instantiate(),"standalone E06 wrapper loads")
	var scene:Node3D=load(DISTRICT if district else BASE).instantiate()
	root.add_child(scene)
	for tick in 8:await physics_frame
	records.append(describe(scene))
	check(records[0].caps.size()==(14 if district else 10),"existing district closures: %s" % records[0].caps.size())
	scene.add_child(SET.instantiate())
	for tick in 8:await physics_frame
	records.append(describe(scene))
	var yard:Node3D=scene.get_node("B23ServiceAssets")
	check(yard.ready_for_review and yard.installed.size()==4,"all four grounded assets installed: %s" % [yard.installed])
	for row:Dictionary in yard.installed:
		var body:=yard.get_node(NodePath(str(row.name))) as StaticBody3D
		var meshes:=body.find_children("*","MeshInstance3D",true,false)
		var colliders:=body.find_children("*","CollisionShape3D",true,false)
		check(meshes.size()>=1 and colliders.size()>=1,"visible mesh and collision present")
		var aabb:=AABB()
		var first:=true
		for each:MeshInstance3D in meshes:
			var b:=each.global_transform*each.get_aabb()
			aabb=b if first else aabb.merge(b)
			first=false
		check(aabb.end.z<41.5,"B23 south corridor reserved")
		check(absf(aabb.position.y-float(row.upper))<.015,"visual support height for %s" % row.name)
		for p:Vector2 in row.samples:
			var h:=surface(p,[body.get_rid()])
			check(not h.is_empty() and str(h.collider.name)=="MacroFormationCollision","prop unsupported")
		var route_hit:=false
		for x:float in [-.8,-.5,-.2,0.,.2,.5,.8]:
			for z:float in [-.8,-.5,-.2,0.,.2,.5,.8]:
				var p:=aabb.get_center()+Vector3(aabb.size.x*.5*x,0.,aabb.size.z*.5*z)
				var h:=surface(Vector2(p.x,p.z))
				if not h.is_empty() and h.collider==body:route_hit=true
		check(route_hit,"equipment native collider can be hit")
		assets.append({"name":row.name,"support_points":row.samples.size(),"support_range_mm":1000.*(float(row.upper)-float(row.lower)),
			"extent_xz":[aabb.position.x,aabb.position.z,aabb.end.x,aabb.end.z],"visible_meshes":meshes.size(),"collision_shapes":colliders.size()})
	check(records[0]==records[1],"road/corridor floor or closures changed")
	print("B23_SERVICE_ASSETS_GATE "+JSON.stringify({"assets":assets,"unchanged_native_columns":records[0].floor.size(),
		"tested_outer_caps":records[0].caps.size(),"unchanged_outer_caps":records[0].caps==records[1].caps,"errors":errs}))
	quit(int(not errs.is_empty()))
