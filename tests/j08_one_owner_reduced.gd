extends SceneTree
## Reduced native acceptance: same +2m compact owner, retaining original cap.
## Does not mount the macro or claim footage.
const SOURCE := preload("res://examples/breakwater_r74/n03_compact_batch/terrain.gd")
const TRIAL := preload("res://examples/breakwater_r74/j08_one_owner/compact.gd")
const TRIAL_SPAN := Vector2(386.75,398.25)
const HOLD := preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")
const ROAD_ID := "N03CompactN12Approach"
const SPAN := Vector2(386.75,394.25)
const S := 394.25
const CAP_END := 395.50
var errors: Array[String] = []
var count := 0

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, msg: String) -> void:
	count += 1
	if not ok: errors.append(msg)

func query(a: Vector3, b: Vector3, excluded: Array[RID]=[]) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(a,b,1,excluded)
	return root.world_3d.direct_space_state.intersect_ray(ray)

func native_body(id: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = id
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	return body

func finish(evidence: Dictionary) -> void:
	evidence["checks"] = count
	evidence["errors"] = errors
	print("J08_ONE_OWNER ",JSON.stringify(evidence))
	quit(int(not errors.is_empty()))

func run() -> void:
	var t := TRIAL.new()
	var traffic := t.load_json(t.P75_TRAFFIC)
	var survey := t.load_json(t.TERRAIN)
	var override := t.load_json(t.OVERLAY)
	var source := t.load_json(t.N03_SPANS)
	var options: Array = source.spans.filter(func(r):return r.id==ROAD_ID)
	var rr: Array = traffic.roads.filter(func(r):return r.road=="N03")
	var profiles: Array = survey.road_profiles.filter(func(r):return r.id=="N03")
	var revisions: Array = override.terrain_profile_overrides.filter(func(r):return r.id=="N03")
	require(options.size()==1 and rr.size()==1 and profiles.size()==1 and revisions.size()<=1, "one committed compact row and N03 profile")
	if not errors.is_empty():
		t.free()
		finish({})
		return
	var row: Dictionary = options[0].duplicate(true)
	var route: Dictionary = rr[0]
	t.grid = survey.grid
	t._batch_load_guards(traffic)
	require(Vector2(row.start_m,row.end_m)==SPAN and row.section=="maintenance" and row.lateral_m==2. and route.width_m==7.3 and is_equal_approx(t.N02_CAP_M,1.25), "unchanged compact maintenance fixture")
	require(not route.sections.any(func(x):return x.type=="hold" and t._batch_overlap(Vector2(SPAN.x-1.25,CAP_END),Vector2(x.from_m,x.to_m))), "original compact formation not in a traffic hold")
	if not errors.is_empty():
		t.free()
		finish({})
		return
	# The stock _batch_load maintenance cross section before the compact override.
	row.profile = (profiles[0] if revisions.is_empty() else revisions[0]).stations_m_x_z_y
	row.width_m = route.width_m
	row.left_pave_m = float(route.width_m)*.5+t.N02_KERB_M+t.BATCH_SHOULDER
	row.right_pave_m = row.left_pave_m
	row.left_cut_m = float(route.width_m)*.5+t.BATCH_EDGE
	row.right_cut_m = row.left_cut_m
	var generated: Dictionary = t._batch_build(row,SPAN)
	require(not generated.is_empty() and row.left_cut_m==4.19 and row.right_cut_m==4.19, "actual compact kernel retained exact guard and cut width")
	if not errors.is_empty():
		t.free()
		finish({})
		return
	t._batch_by_id[ROAD_ID] = row
	var hold := HOLD.new()
	var cap: Dictionary = hold._cap_spec(t,row,S,1.,ROAD_ID+"EndHold")
	require(not cap.is_empty(), "original cap builder accepted end panel")
	if not errors.is_empty():
		hold.free()
		t.free()
		finish({})
		return
	hold.native_prefix = "road_batch"
	hold.route = "N03"
	hold._network_panel(cap)
	var barrier: StaticBody3D = hold.installed[cap.id].body
	hold.remove_child(barrier)
	root.add_child(barrier)
	hold.free()
	var candidate := row.duplicate(true)
	candidate.id = t.CANDIDATE
	var extended: Dictionary = t._batch_build(candidate,TRIAL_SPAN)
	require(not extended.is_empty(),"candidate native cuts accepted by unmodified guard kernel")
	if extended.is_empty():
		t.free()
		finish({"scope":"reduced kernel; no map or coverage","candidate_hard_m":4.})
		return
	var owners:Dictionary={}
	for key:String in extended.parts:
		var faces:PackedVector3Array=extended.parts[key].faces
		if not faces.is_empty():
			owners[key]=native_body(key,faces)
	var max_error:=0.
	for i in 6: await physics_frame
	var support:=0
	for station:float in [393.75,394.24,394.26,394.75,395.25,395.75,396.25,396.75,397.25,397.75,398.20]:
		for u:float in [-3.55,-1.81,0.,1.81,3.55]:
			var p:Vector3=t._batch_xyz(candidate,station,u,TRIAL_SPAN)
			var hit:=query(p+Vector3.UP*.5,p-Vector3.UP*.5,[barrier.get_rid()])
			var ok:bool=not hit.is_empty() and absf(hit.position.y-p.y)<.006
			require(ok,"native asphalt "+str(Vector2(station,u)))
			if ok:
				max_error=maxf(max_error,absf(hit.position.y-p.y))
				support+=1
	var cap_hits:=0
	for i in 21:
		var u:=lerpf(-4.17,4.17,float(i)/20.)
		var p:=Vector3(cap.xz.x+cap.axis.x*u,float(cap.bottom)+.45,cap.xz.y+cap.axis.y*u)
		var d:=Vector3(cap.axis.y,0.,-cap.axis.x)*.5
		var hit:=query(p-d,p+d)
		var ok:bool=not hit.is_empty() and hit.collider==barrier
		require(ok,"original cap obstructs "+str(u))
		cap_hits+=int(ok)
	t.free()
	finish({"scope":"reduced compact kernel; no macro, map or coverage","candidate_hard_m":4.,"cap_station_m":cap.station,"cap_hits":cap_hits,"floor_hits":support,"max_floor_error_mm":max_error*1000.,"cut_quads":extended.cuts.size()})
