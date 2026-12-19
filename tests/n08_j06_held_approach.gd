extends SceneTree
const PREVIOUS := preload("res://examples/breakwater_r74/BreakwaterR74N08JoinTrialQA.tscn")
const MAP := preload("res://examples/breakwater_r74/n08_j06/N08J06HeldApproachQA.tscn")
const ID := "N08J06"
var checks:=0
var errors:Array[String]=[]
var max_yerr:=0.
func _initialize()->void: run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok: errors.append(msg)
func ray(a:Vector3,b:Vector3,ex:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,ex))
func lock(scene:Node)->Dictionary:
	var saved:Dictionary={}
	for c:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		var b:=c.get_parent() as StaticBody3D
		if b==null or str(b.name)=="MacroFormationCollision" or str(b.name).begins_with("N08") or str(b.get_parent().name).begins_with("N08"):
			continue
		var shape_value:Variant = c.shape.get_faces() if c.shape is ConcavePolygonShape3D else c.shape.size if c.shape is BoxShape3D else null
		var sha:=HashingContext.new()
		sha.start(HashingContext.HASH_SHA256)
		sha.update(var_to_bytes(shape_value))
		saved[str(scene.get_path_to(b))+"#"+str(c.get_index())]=[c.global_transform,b.collision_layer,sha.finish().hex_encode()]
	return saved
func _owner_key(b:Node)->String:
	return str(b.get_path()).get_slice("/",3)+":"+str(b.get_parent().name)+":"+str(b.name) if b.name!="MacroFormationCollision" else "MacroFormationCollision"

func _by_owner(a:Array,b:Array)->bool:
	return str(a[0])<str(b[0])

func protected_floor()->Array:
	var result:Array=[]
	for r:Vector4 in [Vector4(-156.,142.,-144.,155.),Vector4(-146.,143.,-137.,154.),Vector4(-158.,162.7,-155.8,164.9),Vector4(-156.,228.,-147.,232.)]:
		for i in 11:
			for j in 9:
				var x:=lerpf(r.x,r.z,float(i)/10.)
				var z:=lerpf(r.y,r.w,float(j)/8.)
				var start:=Vector3(x,7.,z)
				var end:=Vector3(x,-4.,z)
				var exclude:Array[RID]=[]
				var layers:Array=[]
				for k in 12:
					var h:=ray(start,end,exclude)
					if h.is_empty(): break
					layers.append([_owner_key(h.collider),h.position.y])
					exclude.append(h.rid)
				var foremost: String = layers[0][0] if not layers.is_empty() else ""
				layers.sort_custom(_by_owner)
				result.append({"layers":layers,"foremost":foremost})
	return result
func run()->void:
	var old:=PREVIOUS.instantiate()
	root.add_child(old)
	for i in 5: await physics_frame
	var prior:=protected_floor()
	var bodies:=lock(old)
	var legacy:Node=old.get_node("N08OuterHolds")
	if not legacy.closed_ready:
		printerr("Original distal cap witness unavailable")
		quit(2)
		return
	var old_end:Dictionary=legacy.installed["N08Section01EndHold"]
	var end_pose:Transform3D=old_end.body.global_transform
	var end_size:Vector3=old_end.body.get_child(0).shape.size
	var old_ground:=old.get_node("R74Terrain")
	var old_survey:Dictionary={}
	for i in 159:
		var s:=lerpf(17.75,72.25,float(i)/158.)
		old_survey[s] = [old_ground.n08_south_center_at(s),old_ground.n08_south_right_at(s),
			old_ground.n08_south_surface_y(s,-2.7),old_ground.n08_south_surface_y(s,0.),old_ground.n08_south_surface_y(s,2.7)]
	old.free()
	var sc:=MAP.instantiate()
	root.add_child(sc)
	for i in 5: await physics_frame
	var t:=sc.get_node("R74Terrain")
	var caps:=sc.get_node("RoadBatchHolds")
	ck(t.n08_south_installed and absf(t.stats.get("n08_j06_closed_contiguous_m",0.)-58.5)<.00001,"exact replacement module loads: "+str(t.stats.get("n08_j06_closed_contiguous_m")))
	ck(caps.closed_ready and caps.installed.size()==2,"two exact outer caps")
	if not errors.is_empty():
		printerr(errors)
		quit(2)
		return
	var end:Dictionary=caps.installed[ID+"EndHold"]
	ck(end.body.global_transform.is_equal_approx(end_pose) and end.body.get_child(0).shape.size.is_equal_approx(end_size),"old distal physical cap preserved in pose, width and height")
	var after:=protected_floor()
	var new_bodies:=lock(sc)
	for k:String in bodies:
		ck(new_bodies.get(k,[])==bodies[k],"Inherited solid changed: "+k)
	var old_floor_delta_m:=0.
	var top_order_changes:Array[Dictionary]=[]
	for i in prior.size():
		var a:Array=prior[i].layers
		var b:Array=after[i].layers
		ck(a.size()==b.size(),"protected owner count changed %s %s %s" % [i,a,b])
		if prior[i].foremost != after[i].foremost:
			top_order_changes.append({"index":i,"prior":prior[i].foremost,"candidate":after[i].foremost,"prior_layers":a,"candidate_layers":b})
		for j in mini(a.size(),b.size()):
			var delta:=absf(a[j][1]-b[j][1])
			old_floor_delta_m=maxf(old_floor_delta_m,delta)
			ck(a[j][0]==b[j][0] and delta<.00001,"protected owner/level changed %s %s %s" % [i,a,b])
	for s:float in old_survey:
		var p:Array=old_survey[s]
		ck(t.n08_south_center_at(s).is_equal_approx(p[0]) and t.n08_south_right_at(s).is_equal_approx(p[1]),"prior survey centre/normal")
		for pair:Array in [[-2.7,2],[0.,3],[2.7,4]]:
			ck(absf(t.n08_south_surface_y(s,pair[0])-p[pair[1]])<.00001,"prior road grade")
	ck(sc.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single macro owner")
	var omit:Array[RID]=[]
	for cap:Dictionary in caps.installed.values():
		omit.append(cap.body.get_rid())
	var asphalt:=t.get_node(ID+"Carriageway/Collision") as StaticBody3D
	var columns:=0
	for i in 275:
		var s:=lerpf(13.79,72.22,float(i)/274.)
		for u:float in [-3.44,-2.45,-1.2,0.,1.2,2.45,3.44]:
			var p:Vector2=t._e05_west_xz(s,u)
			var y:float=t.n08_south_surface_y(s,u)
			var a:=Vector3(p.x,y+1.,p.y)
			var b:=Vector3(p.x,y-1.,p.y)
			var h:=ray(a,b,omit)
			var exact:bool=not h.is_empty() and h.collider==asphalt
			ck(exact,"exact pavement %.3f/%.3f" % [s,u])
			if exact:
				columns+=1
				var delta:=absf(h.position.y-y)
				max_yerr=maxf(max_yerr,delta)
				ck(delta<.003,"continuous grade")
				if i%7==0:
					var ignore:=omit.duplicate()
					ignore.append(asphalt.get_rid())
					ck(ray(a,b,ignore).is_empty(),"sole asphalt owner")
	for s:float in [17.75,42.25,47.5]:
		var a:Vector3=t.n08_south_center_at(s-.5)
		var b:Vector3=t.n08_south_center_at(s+.5)
		ck(ray(a+Vector3.UP*.55,b+Vector3.UP*.55).is_empty(),"former internal boundary remains open only inside fixture "+str(s))
	var out_regions:Dictionary={}
	for n:Node in t.get_children():
		if not str(n.name).begins_with(ID): continue
		var b:=n.get_node_or_null("Collision") as StaticBody3D
		if b==null:continue
		var sh:=b.get_child(0) as CollisionShape3D
		var data:Array=[]
		for v:Vector3 in sh.shape.get_faces():
			var p:Vector3=sh.global_transform*v
			data.append([p.x,p.y,p.z])
		out_regions[n.name]=data
	var gates:Dictionary={}
	for k:String in caps.installed:
		var outline:Array=[]
		for v:Vector2 in caps.installed[k].footprint:
			outline.append([v.x,v.y])
		gates[k]=outline
	var fn:=OS.get_environment("N08_J06_FOOTPRINT")
	if not fn.is_empty():
		var f:=FileAccess.open(fn,FileAccess.WRITE)
		if f: f.store_string(JSON.stringify({"regions":out_regions,"outer_holds":gates}))
	print("N08_J06_APPROACH ",JSON.stringify({"checks":checks,"failures":errors,"exact_support_columns":columns,"max_y_error_mm":1000.*max_yerr,"protected_floor_columns":prior.size(),"coplanar_top_order_witnesses":top_order_changes,"max_protected_drift_mm":1000.*old_floor_delta_m,"native_prior_shapes":bodies.size(),"status":"CLOSED_N08_APPROACH_ONLY","hard_chainage_m":[13.75,72.25],"increment_over_prior_m":4.}))
	quit(int(not errors.is_empty()))
