extends SceneTree
const MAP := preload("res://examples/breakwater_r74/n04_va_y04_s81_coupon/N04VAY04HeldS81CouponQA.tscn")
var checks := 0
var failures: Array[String] = []
var world: PhysicsDirectSpaceState3D

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool,label: String) -> void:
	checks+=1
	if not ok and failures.size()<25:failures.append(label)

func take(scene: Node3D) -> Dictionary:
	var out: Dictionary={}
	for s: CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		if s.get_parent().get_parent().name=="N04Arm3RightFootway":
			continue
		var shape:=s.shape
		var signature:Variant=""
		if shape is ConcavePolygonShape3D:signature=hash(shape.get_faces())
		elif shape is BoxShape3D:signature=shape.size
		elif shape is ConvexPolygonShape3D:signature=hash(shape.points)
		else:signature=shape
		out[scene.get_path_to(s)]=[s.global_transform,s.disabled,shape.get_class(),signature]
	return out

func ray(a:Vector3,b:Vector3) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func grade(p:Vector3) -> Dictionary:
	return ray(p+Vector3.UP*.5,p-Vector3.UP*.5)

func stop_hits(scene:Node3D) -> Array[int]:
	var gate:=scene.get_node("WorkshopDressing/LockedServiceGate")
	var terrain:=scene.get_node("R74Terrain")
	var hits: Array[int]=[0,0]
	for z: float in [212.2,213.6,215.,216.4,217.8]:
		var point:=Vector3(-89.22,terrain.macro(-89.22,z)+1.1,z)
		for s:float in [-1.,1.]:
			var d:=Vector3.RIGHT*.48*s
			var h:=ray(point+d,point-d)
			hits[0]+=int(not h.is_empty() and gate.is_ancestor_of(h.collider))
	for row:Dictionary in scene.get_node("N04BasinHolds").installed.values():
		var cap:StaticBody3D=row.body
		var p:=cap.global_position+Vector3.UP*.8
		for s:float in [-1.,1.]:
			var d:=cap.global_basis.z*.35*s
			hits[1]+=int(ray(p+d,p-d).get("collider")==cap)
	return hits

func run() -> void:
	print("N04_S81_COUPON_LOADING")
	var scene:=MAP.instantiate() as Node3D
	var fit:=scene.get_node("NativeRampEdgeFit")
	fit.stage_automatically=false
	root.add_child(scene)
	for i:int in 8:await physics_frame
	world=scene.get_world_3d().direct_space_state
	var baseline:=take(scene)
	var old_stops:=stop_hits(scene)
	if old_stops.size()!=2:
		push_error("Original stop witness failed, no replacement attempted")
		quit(1)
		return
	ck(old_stops==[10,12],"original mounted gate and six stops")
	var terrain:=scene.get_node("R74Terrain")
	var walk:=terrain.get_node("N04Arm3RightFootway/Collision")
	var real_walk_shape:ConcavePolygonShape3D=walk.get_child(0).shape
	var old_faces:=real_walk_shape.get_faces()
	var outcome:bool=fit.stage()
	ck(outcome,"stage checked region: "+fit.status)
	if not outcome:
		print("N04_VA_Y04_S81_COUPON_GATE "+JSON.stringify({"checks":checks,"failures":failures,
			"removed_m2":fit.removed_m2,"expected_area_m2":fit.expected_area_m2,"original_walk_unchanged":walk.get_child(0).shape.get_faces()==old_faces}))
		quit(1)
		return
	for i:int in 4:await physics_frame
	var after:=take(scene)
	ck(baseline==after,"physical gates, roads, apron, reserved objects and all other collision signatures identical")
	var current_stops:=stop_hits(scene)
	if current_stops.size()!=2:
		push_error("Post-replacement stop witness failed")
		quit(1)
		return
	ck(old_stops==current_stops and current_stops==[10,12],"all existing real gate and stop rays retained")
	ck(terrain.get_node("N04Arm3RightFootway").get_child_count()==1,"one native ground owner")
	var interior:=0
	var rims:=0
	var max_error:=0.
	var max_rim:=0.
	for i:int in range(0,fit.staged_faces.size(),3):
		var p:Vector3=(fit.staged_faces[i]+fit.staged_faces[i+1]+fit.staged_faces[i+2])/3.
		var h:=grade(p)
		ck(h.get("collider")==walk,"native walk owns interior")
		if h.get("collider")==walk:
			var error:=absf(float(h.position.y)-p.y)
			ck(error<.00010,"interior follows sealed authoring triangles")
			max_error=maxf(max_error,error)
			interior+=1
	for i:int in fit.rim.size():
		var a:Vector3=fit.rim[i]
		var b:Vector3=fit.rim[(i+1)%fit.rim.size()]
		var d:=Vector3(-(b.z-a.z),0.,b.x-a.x).normalized()*.003
		for f:float in [.25,.5,.75]:
			var p:=a.lerp(b,f)
			var x:=grade(p-d)
			var y:=grade(p+d)
			ck(x.get("collider")==walk and y.get("collider")==walk,"both sides of actual feather seam use same walk owner")
			if x.get("collider")==walk and y.get("collider")==walk:
				var delta:=absf(float(x.position.y)-float(y.position.y))
				max_rim=maxf(max_rim,delta)
				ck(delta<.00035,"no lip on outboard bounded edge")
				rims+=1
	print("N04_VA_Y04_S81_COUPON_GATE "+JSON.stringify({"checks":checks,"failures":failures,
		"retained_nonwalk_collision_shapes":baseline.size(),
		"gate_rays_before_and_after_each":current_stops[0],"outside_stop_rays_before_and_after_each":current_stops[1],
		"walk_source_triangles":fit.source_faces,"unchanged_walk_source_triangles":fit.unchanged_source_faces,
		"removed_m2":fit.removed_m2,"footprint_m2":fit.expected_area_m2,
		"interior_probes":interior,"same_owner_rim_probe_pairs":rims,
		"worst_interior_mm":1000.*max_error,"worst_rim_delta_mm_across_6mm":1000.*max_rim,
		"roads_or_paths_credited_m":0.,"crossings_opened":0}))
	quit(int(not failures.is_empty()))
