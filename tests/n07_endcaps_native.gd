extends SceneTree
const BASE:=preload("res://examples/breakwater_r74/n07_b05_link/N07B05LinkQA.tscn")
const CAND:=preload("res://examples/breakwater_r74/n07_endcaps/N07EndcapsQA.tscn")
const ID:="N07B05Continuous"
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
		if "MacroFormationCollision" in p or ID in p:continue
		out[p]=[c.global_transform,c.disabled,hash(PhysicsServer3D.shape_get_data(c.shape.get_rid()))]
	return out
func interior(t:Node)->Dictionary:
	var out:Dictionary={}
	for mesh:MeshInstance3D in t.find_children(ID+"*","MeshInstance3D",false,false):
		var faces:=PackedVector3Array()
		for sid:int in mesh.mesh.get_surface_count():
			var a:Array=mesh.mesh.surface_get_arrays(sid)
			var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
			if uv.size()!=p.size():continue
			for i:int in range(0,p.size(),3):
				var lo:=minf(uv[i].x,minf(uv[i+1].x,uv[i+2].x))
				var hi:=maxf(uv[i].x,maxf(uv[i+1].x,uv[i+2].x))
				if lo>=17. and hi<=100.5:
					faces.append_array([p[i],p[i+1],p[i+2]])
		if faces.size()>0:out[String(mesh.name)]=faces
	return out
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
	var outer1:Dictionary=h.installed[ID+"StartHold"].duplicate()
	var outer2:Dictionary=h.installed[ID+"EndHold"].duplicate()
	var older:=lock(before)
	var kept:=interior(b)
	var sentries:Array[Vector2]=[]
	var witnesses:Array=[]
	for i:int in 81:
		for z:float in [57.02,57.45,58.,58.55,58.98]:
			var p:=Vector2(-244.5+float(i)*.105,z)
			sentries.append(p)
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
	ck(t.batch_rejected.is_empty(),"factory exact nonoverlap "+str(t.batch_rejected))
	ck(pavement!=null and absf(float(t.stats.batch_length_m)-base_m-.99)<.0001,"0.99m same-axis terminal advance")
	ck(sc.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single macro")
	ck(holds.closed_ready and holds.installed.size()==n,"same barrier count; both ends remain physically closed")
	ck(lock(sc)==older,"All non-target native shapes and transforms unchanged")
	if pavement==null or not holds.closed_ready:
		print("N07_TIPS_NATIVE "+JSON.stringify({"checks":checks,"errors":errs}))
		quit(1)
		return
	ck(absf(float(holds.installed[ID+"StartHold"].station)-float(outer1.station)+.5)<.0001,"Advance exact northern cap by 0.50 m")
	ck(absf(float(holds.installed[ID+"EndHold"].station)-float(outer2.station)-.49)<.0001,"Advance exact southern cap by 0.49 m")
	ck(kept.size()>=4 and kept==interior(t),"All original native meshes byte-exact over s17.00–100.50")
	var max_ped_shift:=0.
	for i:int in sentries.size():
		var h2:=ray(sc,sentries[i])
		var prior:Variant=witnesses[i]
		var same:bool=(prior==null and h2.is_empty()) or (prior!=null and not h2.is_empty() and semantic(sc,h2.collider)==prior[0])
		var d:float=absf(h2.position.y-float(prior[1])) if same and prior!=null else 0.
		max_ped_shift=maxf(max_ped_shift,d)
		ck(same and d<.001 and (h2.is_empty() or not ID in str(h2.collider.get_path())),"B05 entrance/connector floor not displaced "+str(sentries[i]))
	var asphalt:=0
	var kerb:=0
	var max_delta:=0.
	for s:float in [16.04,16.13,16.18,16.22,16.42,16.64,100.56,100.78,101.17,101.52,101.56,101.65,101.69]:
		var c:Vector3=t.batch_center_at(ID,s)
		var nrm:Vector2=t.batch_right_at(ID,s)
		for u:float in [-3.08,-2.94,-1.51,-.12,.13,1.53,2.94,3.08]:
			var p:=Vector2(c.x,c.z)+nrm*u
			var y:float=t.batch_surface_y(ID,s,u)
			var hit:=ray(sc,p)
			var ok:bool=not hit.is_empty() and (hit.collider==pavement if absf(u)<3. else (ID in str(hit.collider.get_parent().name) and "Kerb" in str(hit.collider.get_parent().name)))
			if ok:
				max_delta=maxf(max_delta,absf(hit.position.y-y))
				asphalt+=int(absf(u)<3.)
				kerb+=int(absf(u)>3.)
			ck(ok,"Continuous exact asphalt/kerb "+str([s,u]))
	var cap_hits:=0
	var space:=sc.get_world_3d().direct_space_state
	for k:String in ["StartHold","EndHold"]:
		var cap:Dictionary=holds.installed[ID+k]
		var nrm:Vector2=cap.axis
		var across:=Vector3(nrm.x,0.,nrm.y)
		var along:=Vector3(nrm.y,0.,-nrm.x)
		for u:float in [-3.45,-1.40,0.,1.4,3.45]:
			for dir:float in [-1.,1.]:
				var p:=Vector3(cap.xz.x,cap.bottom+.68,cap.xz.y)+across*u
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p-along*.67*dir,p+along*.67*dir,1))
				var ok:bool=not hit.is_empty() and hit.collider==cap.body
				ck(ok,"Exact outer barrier "+k)
				cap_hits+=int(ok)
	var rings:Array=[]
	var row:Dictionary=t._batch_by_id[ID]
	var saved:Dictionary=t._batch_bins
	t._batch_bins={}
	var design:Dictionary=t._batch_build(row,Vector2(15.75,101.99))
	t._batch_bins=saved
	for cut:Dictionary in design.get("cuts",[]):
		var ring:Array=[]
		for v:Vector3 in cut.verts:
			ring.append([v.x,v.z])
		rings.append(ring)
	var cap_rings:Array=[]
	for key:String in [ID+"StartHold",ID+"EndHold"]:
		var ring:Array=[]
		for v:Vector2 in holds.installed[key].footprint:
			ring.append([v.x,v.y])
		cap_rings.append(ring)
	var report:Dictionary={"checks":checks,"errors":errs,"new_m":.99,"new_s_m":[[15.75,16.25],[101.5,101.99]],"closed_hard_m":86.24,
		"unchanged_interior_s_m":[17.,100.5],"unchanged_meshes":kept.size(),"other_shapes_exact":older.size(),
		"protected_pedestrian_witnesses":sentries.size(),"max_pedestrian_drift_mm":max_ped_shift*1000.,"asphalt_rays":asphalt,"kerb_rays":kerb,
		"max_profile_delta_mm":max_delta*1000.,"exact_outer_cap_rays":cap_hits,"caps_after":holds.installed.size(),"cut_rings":rings,"cap_rings":cap_rings}
	var f:=FileAccess.open(OS.get_environment("N07_TIPS_REPORT"),FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify(report))
		f.close()
	report.erase("cut_rings")
	report.erase("cap_rings")
	print("N07_TIPS_NATIVE "+JSON.stringify(report))
	quit(int(not errs.is_empty()))
