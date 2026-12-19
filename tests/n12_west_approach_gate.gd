extends SceneTree
const BASE:=preload("res://examples/breakwater_r74/road_batch_followup/BreakwaterRoadBatchFollowupQA.tscn")
const OPT:=preload("res://examples/breakwater_r74/n12_west_approach/N12WestApproachQA.tscn")
const ID:="ConnectorN12S01675"
var errors:Array[String]=[]
var checks:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:errors.append(msg)
func stable_owner(scene:Node,n:Node)->String:
	var parts:=PackedStringArray()
	while n!=scene and n!=null:
		var text:=str(n.name)
		parts.insert(0,("%s#%s" % [n.get_class(),n.get_index()]) if text.begins_with("@") else text)
		n=n.get_parent()
	return "/".join(parts)
func shell(scene:Node)->Dictionary:
	var d:Dictionary={}
	for c:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		if c.shape==null:continue
		var n:=stable_owner(scene,c.get_parent())+"#"+str(c.get_index())
		if "MacroFormationCollision" in n or ID in n:continue
		d[n]=[c.global_transform,c.disabled,hash(PhysicsServer3D.shape_get_data(c.shape.get_rid()))]
	return d
func mesh_suffix(terrain:Node)->PackedVector3Array:
	var m:=terrain.get_node(ID+"Carriageway") as MeshInstance3D
	var a:=m.mesh.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var r:=PackedVector3Array()
	for i:int in range(0,uv.size(),3):
		if minf(uv[i].x,minf(uv[i+1].x,uv[i+2].x))>=16.75:
			r.append_array([p[i],p[i+1],p[i+2]])
	return r
func run()->void:
	var old:=BASE.instantiate() as Node3D
	root.add_child(old)
	for i in 24:await physics_frame
	var ht:=old.get_node("RoadBatchHolds")
	var bt:=old.get_node("R74Terrain")
	if not ht.closed_ready:
		push_error("Baseline physical caps not ready")
		quit(2)
		return
	var count:int=ht.installed.size()
	var old_far:Dictionary=ht.installed[ID+"EndHold"].duplicate()
	var prior:=shell(old)
	var paving:=mesh_suffix(bt)
	var len_before:float=bt.stats.batch_length_m
	old.queue_free()
	await process_frame
	var fixture:=OPT.instantiate() as Node3D
	root.add_child(fixture)
	for i in 24:await physics_frame
	var terrain:=fixture.get_node("R74Terrain")
	var holds:=fixture.get_node("RoadBatchHolds")
	ck(terrain.batch_rejected.is_empty(),"Factory rejections "+str(terrain.batch_rejected))
	ck(absf(terrain.stats.batch_length_m-len_before-5.5)<.00001,"Exactly 5.50 general-metre gain")
	ck(fixture.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single macro owner")
	var curr:=shell(fixture)
	var drift:Array[Dictionary]=[]
	for k in prior:
		if not curr.has(k) or curr[k]!=prior[k]:
			drift.append({"path":k,"from":prior[k],"to":curr.get(k)})
	for k in curr:
		if not prior.has(k):
			drift.append({"path":k,"added":curr[k]})
	ck(drift.is_empty(),"Every other native collision shape identical")
	if not drift.is_empty():print("N12_DRIFT "+JSON.stringify(drift))
	ck(holds.closed_ready and holds.installed.size()==count and holds.installed.has(ID+"StartHold"),"Cap count retained after replacing former endpoint")
	if not holds.closed_ready:
		print("N12_WEST_APPROACH "+JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	var far:Dictionary=holds.installed[ID+"EndHold"]
	var new_start:Dictionary=holds.installed[ID+"StartHold"]
	for k:String in ["footprint","axis","station","width","bottom"]:
		ck(old_far[k]==far[k],"Old far physical cap unchanged: "+k)
	ck(new_start.terminal==11.25 and absf(new_start.width-7.76)<.00001,"Exact narrower start cap (7.76m) closes all new formation")
	ck(mesh_suffix(terrain)==paving and not paving.is_empty(),"All old N12 hard asphalt triangle positions exact")
	var space:=fixture.get_world_3d().direct_space_state
	var max_y:=0.
	var hits:=0
	var face_rays:=0
	for j:int in 111:
		var s:=11.72+float(j)*.25
		var c:Vector3=terrain.batch_center_at(ID,s)
		var right:Vector2=terrain.batch_right_at(ID,s)
		for u:float in [-2.96,-1.43,-.17,.16,1.40,2.96,-3.08,3.08]:
			var p:=Vector3(c.x+right.x*u,terrain.batch_surface_y(ID,s,u),c.z+right.y*u)
			var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.67,p-Vector3.UP*.67,1))
			var correct:bool=not h.is_empty() and (str(h.collider.get_parent().name)==ID+"Carriageway" if absf(u)<3. else str(h.collider.get_parent().name).begins_with(ID) and "Kerb" in str(h.collider.get_parent().name))
			ck(correct,"Exact raised kerb or carriageway "+str([s,u]))
			if correct:
				max_y=maxf(max_y,absf(h.position.y-p.y))
				hits+=int(absf(u)<3.)
				face_rays+=int(absf(u)>3.)
	var stops:=0
	for spec:Dictionary in [new_start,far]:
		var xz:Vector2=spec.xz
		var q:Vector2=spec.axis
		var vec:=Vector3(q.y,0.,-q.x)
		for u:float in [-3.5,-3.,-1.9,-.63,0.,.63,1.9,3.,3.5]:
			var p:=Vector3(xz.x+q.x*u,spec.bottom+.61,xz.y+q.y*u)
			for sign_:float in [-1.,1.]:
				var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p-vec*sign_*.70,p+vec*sign_*.70,1))
				var ok:bool=not h.is_empty() and h.collider==spec.body
				ck(ok,"Exact bi-directional physical panel "+spec.id)
				stops+=int(ok)
	print("N12_WEST_APPROACH "+JSON.stringify({"checks":checks,"errors":errors,"unchanged_native_shapes":prior.size(),"current_caps":count,
		"preserved_old_asphalt_vertices":paving.size(),"asphalt_rays":hits,"kerb_rays":face_rays,"paired_cap_rays":stops,"max_floor_delta_mm":max_y*1000.,
		"hard_s_m":[11.25,39.5],"added_unique_s_m":[11.25,16.75],"added_unique_m":5.5}))
	quit(int(not errors.is_empty()))
