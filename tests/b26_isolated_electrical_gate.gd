extends SceneTree
const HOST := preload("res://examples/breakwater_r74/BreakwaterR74PremadePass3QA.tscn")
const ADD := preload("res://examples/breakwater_r74/plant_b26/B26IsolatedElectrical.tscn")
const QA := preload("res://examples/breakwater_r74/plant_b26/B26IsolatedElectricalQA.tscn")
var errors: Array[String]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok:errors.append(label)

func ray(p:Vector2,exclude:Array[RID]=[]) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(p.x,11.,p.y),Vector3(p.x,-5.,p.y),1,exclude))

func snap(scene:Node3D)->Dictionary:
	var caps:Dictionary={}
	for name:String in ["N04BasinHolds","P03Holds","E01EastHolds","E05WestHolds"]:
		for c:Dictionary in scene.get_node(name).installed.values():
			caps[c.id]=c.footprint
	var columns:Array=[]
	# Historic B26 access/W403, the W404 approach, and west RL01 boundary.
	for box:Vector4 in [Vector4(-465.9,117.1,-450.1,137.1),Vector4(-447.,102.,-436.,144.),Vector4(-498.,104.,-474.,117.)]:
		for i in 58:
			for j in 19:
				var q:=Vector2(lerpf(box.x,box.z,float(i)/57.),lerpf(box.y,box.w,float(j)/18.))
				var h:=ray(q)
				columns.append([str(h.collider.get_parent().name),str(h.collider.name),h.position.y] if not h.is_empty() else [])
	return {"caps":caps,"columns":columns}

func run()->void:
	check(QA.can_instantiate(),"B26 opt-in wrapper loads")
	var world:=HOST.instantiate()
	root.add_child(world)
	for k in 10:await physics_frame
	var earlier:=snap(world)
	var kit:=ADD.instantiate()
	world.add_child(kit)
	for k in 9:await physics_frame
	var later:=snap(world)
	check(earlier==later and earlier.caps.size()==14,"protected rail/path/cap snapshot")
	check(kit.ready_for_review and kit.placed.size()==3,"all three above-ground installations")
	var facts:Array[Dictionary]=[]
	var count:=0
	for row:Dictionary in kit.placed:
		var body:=kit.get_node(NodePath(str(row.name))) as StaticBody3D
		var footing:CollisionShape3D=body.find_children("*","CollisionShape3D",true,false)[0]
		var hull:=footing.shape as ConvexPolygonShape3D
		check(hull.points.size()==8,"contoured support geometry")
		for i in row.probes.size():
			var native:=ray(row.probes[i],[body.get_rid()])
			check(not native.is_empty() and str(native.collider.name)=="MacroFormationCollision"
				and absf(native.position.y-float(row.old_heights[i]))<.0002,"original ground retained under asset")
		for q in hull.points.slice(4,8):
			var pt:=body.to_global(q)
			var raw:=ray(Vector2(pt.x,pt.z),[body.get_rid()])
			check(not raw.is_empty() and absf(float(raw.position.y)-pt.y-.015)<.0003,"footing toe is genuinely grounded")
		var normal:=ray(Vector2(body.global_position.x,body.global_position.z))
		check(not normal.is_empty() and normal.collider==body,"physical stock collider reached by native ray")
		var stock:=body.get_node("PremadeInspectedParts")
		check(stock.get_child_count()==int(row.premade_count),"selected Pack06 inventory")
		for m:MeshInstance3D in stock.get_children():
			check(m.mesh!=null,"actual imported mesh")
			var a:=m.global_transform*m.get_aabb()
			check(a.position.x>=-462. and a.end.x<=-456.8 and a.position.z>=114. and a.end.z<=117.2,"asset remained in guarded B26 pocket")
			count+=1
		facts.append({"id":row.name,"native_supports":row.probes.size(),"premade_parts":row.premade_count,"support_relief_mm":float(row.surface_relief)*1000.})
	print("B26_ISOLATED_ELECTRICAL "+JSON.stringify({"units":facts,"selected_parts":count,"untouched_route_columns":earlier.columns.size(),
		"tested_caps":earlier.caps.size(),"caps_unchanged":earlier.caps==later.caps,"errors":errors}))
	quit(int(not errors.is_empty()))
