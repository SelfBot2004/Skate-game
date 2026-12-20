extends SceneTree
const MOUNT := "res://examples/breakwater_r74/n06_reprofile/BreakwaterN06ReprofileQA.tscn"
const HASH := "6b1d9928daae3867beddb1110a99468b4b09cf34"

func _initialize()->void:
	call_deferred("run")

func sig(world:PhysicsDirectSpaceState3D, scene:Node3D, x:float,z:float)->Array:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x,12.,z),Vector3(x,-8.,z),1)
	var hit := world.intersect_ray(ray)
	if hit.is_empty(): return []
	var body:Node=hit.collider
	return [str(scene.get_path_to(body)),hit.position.y,hit.normal.x,hit.normal.y,hit.normal.z]

func v(row:Array)->Vector3:
	return Vector3(row[0],row[1],row[2])

func run()->void:
	if Engine.get_version_info().hash!=HASH or Engine.physics_ticks_per_second!=60 or OS.get_cmdline_user_args().size()!=1:
		printerr("incorrect engine or input")
		quit(2)
		return
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var scene:Node3D=(load(MOUNT) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 12:await physics_frame
	var world:=scene.get_world_3d().direct_space_state
	var controls:Array=plan.controls
	var mats:Array=plan.sections
	var n:=mats.size()
	var m:int=mats[0].size()
	var footprint:Array=[]
	var faces:=PackedVector3Array()
	for j in range(n-1):
		for k in range(m-1):
			var a:=v(mats[j][k])
			var b:=v(mats[j+1][k])
			var c:=v(mats[j][k+1])
			var d:=v(mats[j+1][k+1])
			faces.append_array(PackedVector3Array([a,b,c,b,d,c]))
			footprint.append_array([(a+b+c)/3.,(b+d+c)/3.])
	var before:Array=[]
	var pre_interior:Array=[]
	for p:Array in controls:before.append(sig(world,scene,p[0],p[1]))
	for q:Vector3 in footprint:pre_interior.append(sig(world,scene,q.x,q.z))
	# This recoverable collision-only experiment adds one authoring strip; it
	# never changes terrain, kerbs, holds, source routes or prior floor bodies.
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var cnode:=CollisionShape3D.new()
	cnode.shape=shape
	var body:=StaticBody3D.new()
	body.name="N05B03TrialApron"
	body.collision_layer=1
	body.collision_mask=0
	body.add_child(cnode)
	scene.add_child(body)
	for i in 3:await physics_frame
	var delta:Array=[]
	var witness:Array=[]
	var baseline_owners:Dictionary={}
	var behind_owners:Dictionary={}
	var conflicted:=0
	var uncaught:=0
	var clipped_depth:=0.
	var min_native_clearance:=INF
	var max_abs_error:=0.0
	var peak_native_grade:=0.0
	for i in controls.size():
		var p:Array=controls[i]
		var got:=sig(world,scene,p[0],p[1])
		if got!=before[i]:delta.append([p,before[i],got])
		if absf(p[0]+182.)<=.0501 and absf(p[1]+38.)<=.0501:
			witness.append([p,before[i],got])
	for i in footprint.size():
		var q:Vector3=footprint[i]
		var after:=sig(world,scene,q.x,q.z)
		var prior:Array=pre_interior[i]
		var kind:String="empty" if prior.is_empty() else prior[0]
		baseline_owners[kind]=baseline_owners.get(kind,0)+1
		if not prior.is_empty():
			min_native_clearance=minf(min_native_clearance,q.y-prior[1])
			if prior[1]>q.y:
				conflicted+=1
				clipped_depth=maxf(clipped_depth,prior[1]-q.y)
		if after.is_empty() or after[0]!="N05B03TrialApron":
			uncaught+=1
			var blocker:String="empty" if after.is_empty() else after[0]
			behind_owners[blocker]=behind_owners.get(blocker,0)+1
		else:
			max_abs_error=maxf(max_abs_error,absf(after[1]-q.y))
			peak_native_grade=maxf(peak_native_grade,sqrt(after[2]*after[2]+after[4]*after[4])/after[3])
	plan.erase("sections")
	plan.erase("controls")
	print("N05_B03_APRON_NATIVE "+JSON.stringify({"engine":Engine.get_version_info(),"scene":MOUNT,"plan":plan,
		"protected_controls":controls.size(),"protected_mismatches":delta,"historical_column":witness,
		"triangle_midpoints":footprint.size(),"prior_interiors_by_owner":baseline_owners,"blocked_by_owner":behind_owners,
		"preexisting_above_trial":conflicted,"max_preexisting_intrusion_m":clipped_depth,"minimum_separation_from_prior_surface_m":min_native_clearance if is_finite(min_native_clearance) else null,
		"max_height_error_m_visible_from_above":max_abs_error,"peak_visible_native_grade_percent":100.*peak_native_grade,
		"trial_midpoints_not_restored_as_floor":uncaught,"status":"HOLD_FOR_REVIEW_NO_ROUTE"}))
	scene.free()
	quit(1 if not delta.is_empty() or uncaught>0 or max_abs_error>.001 or peak_native_grade>.05 else 0)
