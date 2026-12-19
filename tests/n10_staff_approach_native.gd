extends SceneTree
const BASE:=preload("res://examples/breakwater_r74/n12_west_approach/N12WestApproachQA.tscn")
const OPT:=preload("res://examples/breakwater_r74/n10_parking_approach/N10StaffParkingApproachQA.tscn")
const PLAN:="res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const ID:="N10StaffParkingHeld"
var errors:Array[String]=[]
var checks:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:errors.append(msg)
func stable(scene:Node,n:Node)->String:
	var path:=PackedStringArray()
	while n!=scene and n!=null:
		var t:=str(n.name)
		path.insert(0,("%s#%s" % [n.get_class(),n.get_index()]) if t.begins_with("@") else t)
		n=n.get_parent()
	return "/".join(path)
func lock(scene:Node)->Dictionary:
	var out:Dictionary={}
	for c:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		if c.shape==null:continue
		var p:=stable(scene,c.get_parent())+"#"+str(c.get_index())
		if ID in p or "MacroFormationCollision" in p:continue
		out[p]=[c.global_transform,c.disabled,hash(PhysicsServer3D.shape_get_data(c.shape.get_rid()))]
	return out
func sample(space:PhysicsDirectSpaceState3D,p:Vector2,excluded:Array[RID]=[])->Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,8.,p.y),Vector3(p.x,-4.,p.y),1,excluded))
func support(scene:Node3D,p:Vector2)->Dictionary:
	var h:=sample(scene.get_world_3d().direct_space_state,p)
	return {} if h.is_empty() else {"path":stable(scene,h.collider),"y":h.position.y}
func slots()->Array[Vector2]:
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var coords:Array[Vector2]=[]
	for r:Dictionary in plan.items:
		if r.layer!="parking_bays" or not str(r.id).begins_with("P01-"):continue
		var b:Array=r.bounds
		for x:float in [.08,.5,.92]:
			for z:float in [.08,.5,.92]:
				coords.append(Vector2(lerpf(b[0],b[2],x),lerpf(b[1],b[3],z)))
	return coords
func run()->void:
	var old:=BASE.instantiate() as Node3D
	root.add_child(old)
	for i in 24:await physics_frame
	var orig:=old.get_node("R74Terrain")
	var before_caps:=old.get_node("RoadBatchHolds")
	var before_m:float=orig.stats.batch_length_m
	var n_before:int=before_caps.installed.size()
	ck(before_caps.closed_ready and orig.batch_rejected.is_empty(),"prior fixture exact native source")
	var boxes:=lock(old)
	var parking:=slots()
	ck(parking.size()==396,"all 44 marked P01 bays nine witnesses each")
	var watch:=parking.duplicate()
	for i:int in 61:
		for z:float in [-69.75,-68.5,-66.9,-65.5,-64.25]:
			watch.append(Vector2(-315.5+i,z))
	for i:int in 21:
		for x:float in [-253.90,-253.15,-252.12]:
			watch.append(Vector2(x,-42.25-i))
	var before:Array[Dictionary]=[]
	for p:Vector2 in watch:before.append(support(old,p))
	var corridor_prior:=0
	for i:int in 21:
		var p:=Vector2(-257.5,-43.1-i*.92)
		var h:=support(old,p)
		ck(h.get("path","").ends_with("MacroFormationCollision"),"Only inherited macro floor at proposed driveway "+str(p))
		corridor_prior+=int(h.get("path","").ends_with("MacroFormationCollision"))
	old.queue_free()
	await process_frame
	var sc:=OPT.instantiate() as Node3D
	root.add_child(sc)
	for i in 24:await physics_frame
	var t:=sc.get_node("R74Terrain")
	var holds:=sc.get_node("RoadBatchHolds")
	var body:=t.get_node_or_null(ID+"Carriageway/Collision") as StaticBody3D
	ck(t.batch_rejected.is_empty(),"zero factory rejects "+str(t.batch_rejected))
	ck(body!=null and absf(t.stats.batch_length_m-before_m-19.)<.00001,"true 19m new hard geometry")
	ck(holds.closed_ready and holds.installed.size()==n_before+2,"exactly 2 additional native caps")
	ck(sc.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro owner")
	ck(lock(sc)==boxes,"all old isolated collision shapes/transforms identical")
	if body==null or not holds.closed_ready:
		print("N10_STAFF_NATIVE "+JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	var max_protected_delta:=0.
	for i:int in watch.size():
		var n:=support(sc,watch[i])
		var p:Dictionary=before[i]
		var same:bool=not p.is_empty() and not n.is_empty() and p.path==n.path
		var drift:float=absf(n.y-p.y) if same else INF
		ck(same and drift<.001,"uncut bay/aisle/footway "+str(watch[i]))
		if same:max_protected_delta=maxf(max_protected_delta,drift)
	var space:=sc.get_world_3d().direct_space_state
	var hits:=0
	var kerbs:=0
	var roof:=0
	var max_floor:=0.
	var ex:Array[RID]=[body.get_rid()]
	for j:int in 73:
		var s:=10.20+.25*j
		var c:Vector3=t.batch_center_at(ID,s)
		var axis:Vector2=t.batch_right_at(ID,s)
		for u:float in [-2.56,-2.45,-1.2,-.17,.17,1.2,2.45,2.56]:
			var p:=Vector2(c.x,c.z)+axis*u
			var y:float=t.batch_surface_y(ID,s,u)
			var h:=sample(space,p)
			var stable_owner:bool=not h.is_empty() and (h.collider==body if absf(u)<2.5 else "Kerb" in str(h.collider.get_parent().name) and ID in str(h.collider.get_parent().name))
			ck(stable_owner,"continuous exact pavement/kerb ownership "+str([s,u]))
			if stable_owner:
				max_floor=maxf(max_floor,absf(h.position.y-y))
				kerbs+=int(absf(u)>2.5)
				hits+=int(absf(u)<2.5)
			if absf(u)<2.5:
				var h2:=sample(space,p,ex)
				ck(h2.is_empty() or h2.position.y<=y-.003,"no competing surface inside driveway")
				roof+=int(h2.is_empty() or h2.position.y<=y-.003)
	var rays:=0
	var sweeps:=0
	var ball:=SphereShape3D.new()
	ball.radius=.12
	for label:String in ["StartHold","EndHold"]:
		var spec:Dictionary=holds.installed[ID+label]
		ck(absf(spec.width-6.18)<.00001,"cap closes actual narrow formation +100mm")
		var c:Vector2=spec.xz
		var axis:Vector2=spec.axis
		var along:=Vector3(axis.y,0.,-axis.x)
		for side:float in [-2.90,-2.,0.,2.,2.90]:
			for dir:float in [-1.,1.]:
				var p:=Vector3(c.x+axis.x*side,spec.bottom+.60,c.y+axis.y*side)
				var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p-along*dir*.75,p+along*dir*.75,1))
				var exact:bool=not h.is_empty() and h.collider==spec.body
				ck(exact,"exact bidirectional cap ray "+label)
				rays+=int(exact)
				var query:=PhysicsShapeQueryParameters3D.new()
				query.shape=ball
				query.transform=Transform3D(Basis.IDENTITY,p-along*dir*.85)
				query.motion=along*dir*1.70
				query.collision_mask=1
				var sweep:=space.cast_motion(query)
				query.transform.origin+=query.motion*minf(1.,sweep[1]+.003)
				var hit:=space.get_rest_info(query)
				var physical:bool=sweep[0]<.8 and not hit.is_empty() and hit.collider_id==spec.body.get_instance_id()
				ck(physical,"exact independent physical sphere stop "+label)
				sweeps+=int(physical)
	print("N10_STAFF_NATIVE "+JSON.stringify({"checks":checks,"errors":errors,"added_unique_m":19.,"hard_s_m":[9.75,28.75],
		"native_before_witnesses":corridor_prior,"old_shapes_exact":boxes.size(),"preserved_parking_aisle_walk_rays":watch.size(),"preserved_bay_rays":parking.size(),
		"max_protected_floor_delta_mm":max_protected_delta*1000.,"asphalt_rays":hits,"kerb_rays":kerbs,"single_owner_asphalt_rays":roof,
		"max_grade_delta_mm":max_floor*1000.,"exact_cap_rays":rays,"exact_cap_sweeps":sweeps,"total_caps":holds.installed.size()}))
	quit(int(not errors.is_empty()))
