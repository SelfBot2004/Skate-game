extends SceneTree
const BASE:=preload("res://examples/breakwater_r74/n12_west_approach/N12WestApproachQA.tscn")
const CAND:=preload("res://examples/breakwater_r74/n06_j14_approach/N06J14WestApproachQA.tscn")
const ID:="N06ServiceBeforeJ14"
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
func suffix(terrain:Node,id:String)->PackedVector3Array:
	var a:Array=terrain.get_node(id+"Carriageway").mesh.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var z:=PackedVector3Array()
	for i:int in range(0,p.size(),3):
		if minf(uv[i].x,minf(uv[i+1].x,uv[i+2].x))>=88.5:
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
	ck(h.closed_ready and b.batch_rejected.is_empty(),"Known original independently capped approach")
	var n:int=h.installed.size()
	var base_m:float=b.stats.batch_length_m
	var outer2:Dictionary=h.installed[ID+"EndHold"].duplicate()
	var older:=lock(before)
	var last:=suffix(b,ID)
	ck(last.size()>0,"Old asphalt at retained east stop sampled")
	var sentries:Array[Vector2]=[]
	var witnesses:Array=[]
	var ribbons:Array = [[Vector2(-270.,125.),Vector2(-238.,125.)],
		[Vector2(-268.663600,126.625498),Vector2(-256.818971,127.727588)],
		[Vector2(-256.818971,127.727588),Vector2(-250.,125.)]]
	for segment:Array in ribbons:
		var a:Vector2=segment[0]
		var z:Vector2=segment[1]
		var d:Vector2=(z-a).normalized().orthogonal()
		for i:int in 61:
			for w:float in [-1.67,-.85,0.,.85,1.67]:
				var p:=a.lerp(z,float(i)/60.)+d*w
				sentries.append(p)
	for i:int in 8:
		for j:int in 8:
			sentries.append(Vector2(-257.44,138.4)+Vector2(i-3.5,j-3.5)*.14)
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
	ck(t.batch_rejected.is_empty(),"factory exact nonoverlap "+str(t.batch_rejected))
	ck(pavement!=null and is_equal_approx(float(t.stats.batch_length_m)-base_m,4.25),"4.25m genuine incremental interior")
	ck(sc.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single macro")
	ck(holds.closed_ready and holds.installed.size()==n,"cap count retained, only western screen moved")
	ck(lock(sc)==older,"All non-target native shapes and transforms unchanged")
	if pavement==null or not holds.closed_ready:
		print("N06_J14_NATIVE "+JSON.stringify({"checks":checks,"errors":errs}))
		quit(1)
		return
	for field:String in ["footprint","bottom","station","width","axis"]:
		ck(outer2[field]==holds.installed[ID+"EndHold"][field],"Old J14-facing cap preserved "+field)
	ck(last==suffix(t,ID),"Exact older asphalt triangles retained past the taper")
	ck(is_equal_approx(float(holds.installed[ID+"StartHold"].terminal),77.5),"New exact west terminal")
	var max_ped_shift:=0.
	for i:int in sentries.size():
		var h2:=ray(sc,sentries[i])
		var prior:Variant=witnesses[i]
		var same:bool=(prior==null and h2.is_empty()) or (prior!=null and not h2.is_empty() and semantic(sc,h2.collider)==prior[0])
		var d:float=absf(h2.position.y-float(prior[1])) if same and prior!=null else 0.
		max_ped_shift=maxf(max_ped_shift,d)
		ck(same and d<.001 and (h2.is_empty() or not ID in str(h2.collider.get_path())),"K3-12/K3-13 and lamp support not displaced "+str(sentries[i]))
	var asphalt:=0
	var kerb:=0
	var max_delta:=0.
	for j:int in 129:
		var s:=77.79+j*.093
		var c:Vector3=t.batch_center_at(ID,s)
		var nrm:Vector2=t.batch_right_at(ID,s)
		for u:float in [-3.58,-3.44,-1.71,-.12,.13,1.74,3.44,3.58]:
			var p:=Vector2(c.x,c.z)+nrm*u
			var y:float=t.batch_surface_y(ID,s,u)
			var hit:=ray(sc,p)
			var ok:bool=not hit.is_empty() and (hit.collider==pavement if absf(u)<3.5 else (ID in str(hit.collider.get_parent().name) and "Kerb" in str(hit.collider.get_parent().name)))
			if ok:
				max_delta=maxf(max_delta,absf(hit.position.y-y))
				asphalt+=int(absf(u)<3.5)
				kerb+=int(absf(u)>3.5)
			ck(ok,"Continuous exact asphalt/kerb "+str([s,u]))
	var cap_hits:=0
	var space:=sc.get_world_3d().direct_space_state
	for k:String in ["StartHold","EndHold"]:
		var cap:Dictionary=holds.installed[ID+k]
		var nrm:Vector2=cap.axis
		var across:=Vector3(nrm.x,0.,nrm.y)
		var along:=Vector3(nrm.y,0.,-nrm.x)
		for u:float in [-3.53,-1.40,0.,1.4,3.53]:
			for dir:float in [-1.,1.]:
				var p:=Vector3(cap.xz.x,cap.bottom+.68,cap.xz.y)+across*u
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p-along*.67*dir,p+along*.67*dir,1))
				var ok:bool=not hit.is_empty() and hit.collider==cap.body
				ck(ok,"Exact outer barrier "+k)
				cap_hits+=int(ok)
	print("N06_J14_NATIVE "+JSON.stringify({"checks":checks,"errors":errs,"new_m":4.25,"new_s_m":[77.5,81.75],"closed_hard_m":12.75,
		"altered_existing_interval_upper_bound_s_m":[81.75,88.5],"untouched_hard_vertices":last.size(),"other_shapes_exact":older.size(),
		"protected_pedestrian_witnesses":sentries.size(),"max_pedestrian_drift_mm":max_ped_shift*1000.,"asphalt_rays":asphalt,"kerb_rays":kerb,
		"max_profile_delta_mm":max_delta*1000.,"exact_outer_cap_rays":cap_hits,"caps_after":holds.installed.size()}))
	quit(int(not errs.is_empty()))
