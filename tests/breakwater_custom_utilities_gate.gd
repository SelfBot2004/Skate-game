extends SceneTree
## Full native Pass4 host comparison. Probes inspect paths, caps, toes,
## modular spool placement and the actual same-body plant colliders.
const HOST := preload("res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn")
const ASSEMBLY := preload("res://examples/breakwater_r74/custom_utilities/Utilities.tscn")
const WRAPPER := preload("res://examples/breakwater_r74/custom_utilities/UtilitiesQA.tscn")
var errs:Array[String]=[]
func _initialize()->void:run.call_deferred()
func check(passed:bool,key:String)->void:
	if not passed:errs.append(key)

func ray(q:Vector2,excluded:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(q.x,5.,q.y),Vector3(q.x,-5.,q.y),1,excluded))

func snapshot(scene:Node3D)->Dictionary:
	var caps:Dictionary={}
	for key in ["N04BasinHolds","P03Holds","E01EastHolds","E05WestHolds"]:
		for c:Dictionary in scene.get_node(key).installed.values():caps[c.id]=c.footprint
	var columns:Array=[]
	for zone:Vector4 in [Vector4(-56.,109.10,-31.,111.38),Vector4(-55.,87.,-32.,96.),Vector4(-35.4,94.,-29.,115.)]:
		for i in 72:
			for j in 17:
				var q:=Vector2(lerpf(zone.x,zone.z,float(i)/71.),lerpf(zone.y,zone.w,float(j)/16.))
				var h:=ray(q)
				columns.append([str(h.collider.get_parent().name),str(h.collider.name),h.position.y] if not h.is_empty() else [])
	return {"caps":caps,"columns":columns}

func run()->void:
	check(WRAPPER.can_instantiate(),"independent preview imports")
	var host:=HOST.instantiate()
	root.add_child(host)
	for tick in 10:await physics_frame
	var before:=snapshot(host)
	var plant:=ASSEMBLY.instantiate()
	host.add_child(plant)
	for tick in 8:await physics_frame
	var after:=snapshot(host)
	check(host.get_node("Pass3Plant").ready_for_review,"existing plant remains installed")
	check(before==after,"native egress, roads or barriers changed")
	check(after.caps.size()==14,"14 original outer caps held")
	check(plant.ready_for_review and plant.installed.size()==2,"two supported independent skids")
	var total_spools:=0
	var records:Array[Dictionary]=[]
	for row:Dictionary in plant.installed:
		var island:=plant.get_node(NodePath(String(row.name))) as StaticBody3D
		var vis:=island.get_node("LevelPlinthWithGroundCutToes") as MeshInstance3D
		var bounds:=vis.global_transform*vis.get_aabb()
		check(bounds.position.z>111.4,"staff egress envelope remained untouched")
		check(absf(bounds.end.y-float(row.mesh_top_y))<.0001,"level plinth top at expected datum")
		var foot:=island.find_children("*","CollisionShape3D",true,false)[0] as CollisionShape3D
		var hull:=foot.shape as ConvexPolygonShape3D
		check(hull.points.size()==8,"contoured footing collider retains eight authored points")
		for p:Vector2 in row.native_support_points:
			var raw:=ray(p,[island.get_rid()])
			check(not raw.is_empty() and String(raw.collider.name)=="MacroFormationCollision","native underlay still owns this ground")
		for q in hull.points.slice(4,8):
			var corner:=island.to_global(q)
			var raw:=ray(Vector2(corner.x,corner.z),[island.get_rid()])
			check(not raw.is_empty() and absf(float(raw.position.y)-corner.y-.015)<.0002,"native sloping ground exactly overlaps footing toes")
		var spools:=island.get_node("FlangedPremadeSpools")
		check(spools.get_child_count()==int(row.pipe_count),"selected Pack05 spool count")
		for part:MeshInstance3D in spools.get_children():
			var p:=part.global_position
			var h:=ray(Vector2(p.x,p.z))
			check(part.mesh!=null and not h.is_empty() and h.collider==island and h.position.y>p.y,"premade spool and physical body both present")
			total_spools+=1
		for x:float in [-.72,.72]:
			for z:float in [-.85,.85]:
				var q:=Vector2(bounds.get_center().x+bounds.size.x*.5*x,bounds.get_center().z+bounds.size.z*.5*z)
				var ground:=ray(q)
				check(not ground.is_empty() and ground.collider==island,"solid footing seen on all tested corners")
		records.append({"id":row.name,"source_spools":row.pipe_count,"native_supports":row.native_support_points.size(),
			"footing_vertices":hull.points.size(),"relief_mm":(float(row.high)-float(row.low))*1000.,
			"footprint_xz":[bounds.position.x,bounds.position.z,bounds.end.x,bounds.end.z]})
	check(total_spools==4,"four additional Pack05 spool instances")
	print("CUSTOM_UTILITIES_GATE "+JSON.stringify({"units":records,"total_imported_spools":total_spools,
		"untouched_route_columns":before.columns.size(),"untouched_caps":before.caps==after.caps,"tested_caps":before.caps.size(),"errors":errs}))
	quit(int(not errs.is_empty()))
