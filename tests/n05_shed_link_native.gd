extends SceneTree
const BASE:=preload("res://examples/breakwater_r74/n05_welfare_bounded/BreakwaterN05WelfareBoundedQA.tscn")
const CAND:=preload("res://examples/breakwater_r74/n05_shed_link/N05ShedLinkQA.tscn")
const ID:="N05ShedContinuous"
const OLD_N:="N05WelfareBoundedEast"
const OLD_S:="N05ShedApproach"
var errs:Array[String]=[]
var checks:=0
func _initialize()->void:go.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:errs.append(msg)
func semantic(scene:Node,n:Node)->String:
	var p:=PackedStringArray()
	while n!=scene and n!=null:
		var k:=str(n.name)
		p.insert(0,("%s#%s" % [n.get_class(),n.get_index()]) if k.begins_with("@") else k)
		n=n.get_parent()
	return "/".join(p)
func lock(scene:Node)->Dictionary:
	var out:Dictionary={}
	for c:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		if c.shape==null:continue
		var p:=semantic(scene,c.get_parent())+"#"+str(c.get_index())
		if "MacroFormationCollision" in p or ID in p or OLD_N in p or OLD_S in p:continue
		out[p]=[c.global_transform,c.disabled,hash(PhysicsServer3D.shape_get_data(c.shape.get_rid()))]
	return out
func prefix(terrain:Node,id:String,early:bool)->PackedVector3Array:
	var a:Array=terrain.get_node(id+"Carriageway").mesh.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var z:=PackedVector3Array()
	for i:int in range(0,p.size(),3):
		if (maxf(uv[i].x,maxf(uv[i+1].x,uv[i+2].x))<=163.5 if early else minf(uv[i].x,minf(uv[i+1].x,uv[i+2].x))>=174.25):
			z.append_array([p[i],p[i+1],p[i+2]])
	return z
func ray(scene:Node3D,p:Vector2)->Dictionary:
	return scene.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,8.,p.y),Vector3(p.x,-4.,p.y),1))
func go()->void:
	var before:=BASE.instantiate() as Node3D
	root.add_child(before)
	for i in 24:await physics_frame
	var b:=before.get_node("R74Terrain")
	var h:=before.get_node("RoadBatchHolds")
	ck(h.closed_ready and b.batch_rejected.is_empty(),"Known original independently closed arms")
	var n:int=h.installed.size()
	var base_m:float=b.stats.batch_length_m
	print("N05_BASE_MOUNT_READY",base_m)
	var outer1:Dictionary=h.installed[OLD_N+"StartHold"].duplicate()
	var outer2:Dictionary=h.installed[OLD_S+"EndHold"].duplicate()
	var older:=lock(before)
	var first:=prefix(b,OLD_N,true)
	var last:=prefix(b,OLD_S,false)
	var sentries:Array[Vector2]=[]
	var witnesses:Array=[]
	# Exact OGR-verified B04 reserve samples, plus broad nearby controls.
	# A former z=-32.75 control strip was on the existing target road,
	# outside either B04 polygon. Keep it separate from reserve invariants.
	var samples:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://examples/breakwater_r74/n05_shed_link/protected_witnesses.json"))
	for name:String in ["W6-B04","ACC-B04"]:
		for row:Array in samples[name]:sentries.append(Vector2(row[0],row[1]))
	var exact_reserved:=sentries.size()
	for i:int in 75:
		for z:float in [-42.75,-41.25,-39.75,-38.25,-35.1]:
			sentries.append(Vector2(-176.6+float(i)*.25,z))
	for p:Vector2 in sentries:
		var c:=ray(before,p)
		witnesses.append(null if c.is_empty() else [semantic(before,c.collider),c.position.y])
	before.queue_free()
	await process_frame
	var sc:=CAND.instantiate() as Node3D
	root.add_child(sc)
	for i in 24:await physics_frame
	var t:=sc.get_node("R74Terrain")
	var holds:=sc.get_node("RoadBatchHolds")
	var pavement:=t.get_node_or_null(ID+"Carriageway/Collision") as StaticBody3D
	print("N05_CANDIDATE_MOUNT_READY",t.stats.batch_length_m)
	ck(t.batch_rejected.is_empty(),"factory exact nonoverlap "+str(t.batch_rejected))
	ck(pavement!=null and is_equal_approx(float(t.stats.batch_length_m)-base_m,2.75),"2.75m genuine incremental interior")
	ck(sc.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single macro")
	ck(holds.closed_ready and holds.installed.size()==n-2,"exact outer closure remains, old internal QA separators removed")
	ck(lock(sc)==older,"All non-target native shapes and transforms unchanged")
	if pavement==null or not holds.closed_ready:
		print("N05_SHED_LINK_NATIVE "+JSON.stringify({"checks":checks,"errors":errs}))
		quit(1)
		return
	for field:String in ["footprint","bottom","station","width","axis"]:
		ck(outer1[field]==holds.installed[ID+"StartHold"][field],"Old welfare cap preserved "+field)
		ck(outer2[field]==holds.installed[ID+"EndHold"][field],"Old shed cap preserved "+field)
	ck(first==prefix(t,ID,true) and last==prefix(t,ID,false),"Exact unchanged asphalt triangles both sides of realignment window")
	var max_ped_shift:=0.
	for i:int in sentries.size():
		var h2:=ray(sc,sentries[i])
		var prior:Variant=witnesses[i]
		var same:bool=(prior==null and h2.is_empty()) or (prior!=null and not h2.is_empty() and semantic(sc,h2.collider)==prior[0])
		var d:float=absf(h2.position.y-float(prior[1])) if same and prior!=null else 0.
		max_ped_shift=maxf(max_ped_shift,d)
		ck(same and d<.001 and (h2.is_empty() or not ID in str(h2.collider.get_path())),"B04 entrance/connector floor not displaced "+str(sentries[i]))
	var asphalt:=0
	var kerb:=0
	var max_delta:=0.
	for j:int in 129:
		var s:=161.52+j*.116
		var c:Vector3=t.batch_center_at(ID,s)
		var nrm:Vector2=t.batch_right_at(ID,s)
		for u:float in [-2.83,-2.66,-1.51,-.12,.13,1.53,2.66,2.83]:
			var p:=Vector2(c.x,c.z)+nrm*u
			var y:float=t.batch_surface_y(ID,s,u)
			var hit:=ray(sc,p)
			var ok:bool=not hit.is_empty() and (hit.collider==pavement if absf(u)<2.75 else (ID in str(hit.collider.get_parent().name) and "Kerb" in str(hit.collider.get_parent().name)))
			if ok:
				max_delta=maxf(max_delta,absf(hit.position.y-y))
				asphalt+=int(absf(u)<2.75)
				kerb+=int(absf(u)>2.75)
			ck(ok,"Continuous exact asphalt/kerb "+str([s,u]))
	ck(max_delta<=.008,"Exact analytic surface envelope")
	var cap_hits:=0
	var space:=sc.get_world_3d().direct_space_state
	for k:String in ["StartHold","EndHold"]:
		var cap:Dictionary=holds.installed[ID+k]
		var nrm:Vector2=cap.axis
		var across:=Vector3(nrm.x,0.,nrm.y)
		var along:=Vector3(nrm.y,0.,-nrm.x)
		for u:float in [-3.,-1.35,0.,1.35,3.]:
			for dir:float in [-1.,1.]:
				var p:=Vector3(cap.xz.x,cap.bottom+.68,cap.xz.y)+across*u
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p-along*.67*dir,p+along*.67*dir,1))
				var ok:bool=not hit.is_empty() and hit.collider==cap.body
				ck(ok,"Exact outer barrier "+k)
				cap_hits+=int(ok)
	print("N05_SHED_LINK_NATIVE "+JSON.stringify({"checks":checks,"errors":errs,"new_m":2.75,"new_s_m":[166.25,169.],"closed_hard_m":16.25,
		"altered_existing_interval_upper_bound_s_m":[163.5,174.25],"untouched_hard_vertices":first.size()+last.size(),"other_shapes_exact":older.size(),
		"protected_pedestrian_witnesses":sentries.size(),"exact_reserve_witnesses":exact_reserved,"max_pedestrian_drift_mm":max_ped_shift*1000.,"asphalt_rays":asphalt,"kerb_rays":kerb,
		"max_profile_delta_mm":max_delta*1000.,"exact_outer_cap_rays":cap_hits,"caps_after":holds.installed.size()}))
	quit(int(not errs.is_empty()))
