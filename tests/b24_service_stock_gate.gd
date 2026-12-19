extends SceneTree
## B24 premade asset injection A/B in the real combined district host.
const BASE := preload("res://examples/breakwater_r74/BreakwaterR74PremadeAssetPassQA.tscn")
const GOODS := preload("res://examples/breakwater_r74/workshop_b24/B24ServiceStock.tscn")
const WRAPPER := preload("res://examples/breakwater_r74/workshop_b24/B24ServiceStockQA.tscn")
var errors:Array[String]=[]
func _initialize()->void:run.call_deferred()
func ok(pass_gate:bool,label:String)->void:
	if not pass_gate:errors.append(label)

func ray(xz:Vector2,exclude:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(xz.x,5.,xz.y),Vector3(xz.x,-5.,xz.y),1,exclude))

func snap(n:Node3D)->Dictionary:
	var caps:Dictionary={}
	for key in ["N04BasinHolds","P03Holds","E01EastHolds","E05WestHolds"]:
		var owner:=n.get_node(key)
		for prop:Dictionary in owner.installed.values():caps[prop.id]=prop.footprint
	var road:Array=[]
	for zone:Vector4 in [Vector4(.85,34.51,26.95,36.95),Vector4(27.0,26.,37.,51.),Vector4(-2.,7.,29.,28.)]:
		for i in 66:
			for j in 15:
				var at:=Vector2(lerpf(zone.x,zone.z,float(i)/65.),lerpf(zone.y,zone.w,float(j)/14.))
				var h:=ray(at)
				road.append([str(h.collider.get_parent().name),str(h.collider.name),h.position.y] if not h.is_empty() else [])
	return {"caps":caps,"road":road}

func run()->void:
	ok(WRAPPER.can_instantiate(),"standalone review wrapper loads")
	var host:Node3D=BASE.instantiate()
	root.add_child(host)
	for tick in 10:await physics_frame
	var before:=snap(host)
	var inserted:=GOODS.instantiate()
	host.add_child(inserted)
	for tick in 9:await physics_frame
	var after:=snap(host)
	ok(before==after,"existing pavement, corridor or outer holds moved")
	ok(before.caps.size()==14,"14 combined-host closures")
	ok(inserted.ready_for_review and inserted.installed.size()==6,"all six placements supported")
	var rows:Array[Dictionary]=[]
	var total_meshes:=0
	var max_grade:=0.
	for row:Dictionary in inserted.installed:
		var obj:=inserted.get_node(NodePath(str(row.name))) as StaticBody3D
		var parts:=obj.find_children("*","MeshInstance3D",true,false)
		var col:=obj.get_child(1) as CollisionShape3D
		var hull:=AABB()
		var first:=true
		for mesh:MeshInstance3D in parts:
			var a:=mesh.global_transform*mesh.get_aabb()
			hull=a if first else hull.merge(a)
			first=false
		ok(not parts.is_empty(),"asset model meshes loaded")
		ok(hull.end.z<34.5 and str(obj.name)==str(row.name),"B24 reserve and identity")
		ok(absf(hull.position.y-float(row.high))<.003,"visual closest foot mounted")
		for p:Vector2 in row.samples:
			var h:=ray(p,[obj.get_rid()])
			ok(not h.is_empty() and str(h.collider.name)=="MacroFormationCollision","native ground under prop")
		var hit:=ray(Vector2(col.global_position.x,col.global_position.z))
		ok(not hit.is_empty() and hit.collider==obj and col.shape is BoxShape3D,"visible equipment proxy stops native ray")
		total_meshes+=parts.size()
		var relief:=float(row.high)-float(row.low)
		max_grade=maxf(max_grade,relief)
		rows.append({"id":row.name,"native_support_count":row.samples.size(),"relief_mm":relief*1000.,
			"aabb_xz":[hull.position.x,hull.position.z,hull.end.x,hull.end.z],"mesh_count":parts.size()})
	print("B24_SERVICE_STOCK_GATE "+JSON.stringify({"entries":rows,"visible_mesh_count":total_meshes,
		"max_support_relief_mm":max_grade*1000.,"untouched_columns":before.road.size(),
		"unchanged_outer_caps":before.caps==after.caps,"tested_caps":before.caps.size(),"errors":errors}))
	quit(int(not errors.is_empty()))
