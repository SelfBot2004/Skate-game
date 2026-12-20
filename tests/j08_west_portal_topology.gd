extends SceneTree
## Focused native slice: published compact kernel triangles and cap only.
## No shared scene or macro mount, no additions to the road network.
const SOURCE := preload("res://examples/breakwater_r74/n03_compact_batch/terrain.gd")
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

func draft_center(t: Node, row: Dictionary, s: float) -> Vector3:
	var stock := row.duplicate()
	stock.id = "J08DraftUnshiftedAxis"
	var u := clampf((s-S)/14.,0.,1.)
	var c2 := u*u*u*(10.+u*(-15.+6.*u))
	var shifted:Vector3 = t._batch_center(row,s)
	return shifted.lerp(t._batch_center(stock,s),c2)

func draft_asphalt(t: Node, row: Dictionary, s: float, u: float) -> Vector3:
	var c := draft_center(t,row,s)
	var d := draft_center(t,row,s+.12)-draft_center(t,row,s-.12)
	c += Vector3(-d.z,0.,d.x).normalized()*u
	c.y -= t._n02_crown_at(u)
	return c

func finish(evidence: Dictionary) -> void:
	evidence["checks"] = count
	evidence["errors"] = errors
	print("J08_WEST_PORTAL_TOPOLOGY ",JSON.stringify(evidence))
	quit(int(not errors.is_empty()))

func run() -> void:
	var t := SOURCE.new()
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
	var owners: Dictionary = {}
	for key: String in generated.parts:
		var faces: PackedVector3Array = generated.parts[key].faces
		if not faces.is_empty(): owners[key] = native_body(key,faces)
	for i in 4: await physics_frame
	var max_error := 0.
	var terminal_rows: Array = []
	for s: float in [S-.25,S-.001,S+.001,S+.25,S+.75,CAP_END-.01]:
		for u: float in [-4.16,-4.00,-3.69,-3.63,-1.81,0.,1.81,3.63,3.69,4.00,4.16]:
			var p: Vector3 = t._batch_xyz(row,s,u,SPAN)
			var hit := query(p+Vector3.UP,p-Vector3.UP,[barrier.get_rid()])
			var error := INF if hit.is_empty() else absf(hit.position.y-p.y)
			require(not hit.is_empty() and error<=.006,"native surface "+str(Vector2(s,u)))
			if not is_finite(error): continue
			max_error = maxf(max_error,error)
			if is_equal_approx(s,S-.001) or is_equal_approx(s,S+.001):
				terminal_rows.append({"chainage":s,"offset":u,"owner":hit.collider.name,"xz":[p.x,p.z],"y":hit.position.y})
	var footprint: Array = []
	for p: Vector2 in cap.footprint: footprint.append([p.x,p.y])
	var guard_axes: Vector2 = cap.axis
	var hit_count := 0
	for i in 21:
		var u := lerpf(-4.17,4.17,float(i)/20.)
		var p := Vector3(cap.xz.x+guard_axes.x*u, float(cap.bottom)+.45,cap.xz.y+guard_axes.y*u)
		var step := Vector3(guard_axes.y,0.,-guard_axes.x)*.5
		var hit := query(p-step,p+step)
		var ok: bool = not hit.is_empty() and hit.collider==barrier
		require(ok,"actual cap obstructs lane at "+str(u))
		hit_count += int(ok)
	# Counterfactual only: project the draft, without constructing its mesh
	# or altering the original cap. This exposes the duplicate surface risk.
	var revision_rows: Array = []
	var non_feather_rows: Array = []
	var smallest := INF
	var biggest := -INF
	for s: float in [S+.12,S+.25,S+.75,CAP_END-.08]:
		for u: float in [-3.63,-1.81,0.,1.81,3.63]:
			var draft := draft_asphalt(t,row,s,u)
			var hit := query(draft+Vector3.UP,draft-Vector3.UP,[barrier.get_rid()])
			var on_feather: bool = not hit.is_empty() and hit.collider==owners["TieInCaps"]
			if not on_feather:
				non_feather_rows.append({"s":s,"offset":u,"owner":null if hit.is_empty() else str(hit.collider.name)})
				continue
			var dy: float = 1000.*(draft.y-hit.position.y)
			smallest = minf(smallest,dy)
			biggest = maxf(biggest,dy)
			revision_rows.append({"s":s,"offset":u,"draft_minus_old_mm":dy})
	require(revision_rows.size()==19 and non_feather_rows==[{"s":395.42,"offset":3.63,"owner":null}],
		"pinned draft projects onto 19 tie-in witnesses and exits the local slice once")
	var first_downstream_hold := INF
	for section: Dictionary in route.sections:
		if section.type=="hold" and float(section.from_m)>CAP_END:
			first_downstream_hold = minf(first_downstream_hold,float(section.from_m))
	require(is_finite(first_downstream_hold),"next protected hold is registered")
	var room := first_downstream_hold-CAP_END
	var admissible_hard_length := room-2.*t.N02_CAP_M
	var tie: Vector3 = t._batch_xyz(row,S,0.,SPAN)
	var far: Vector3 = t._batch_xyz(row,CAP_END,0.,SPAN)
	var past: Vector3 = t._batch_xyz(row,S-.25,0.,SPAN)
	var grade: float = (tie.y-past.y)/Vector2(tie.x-past.x,tie.z-past.z).length()*100.
	var parts := {}
	for key: String in generated.parts: parts[key] = generated.parts[key].faces.size()/3
	var evidence := {"scope":"compact generator slice and original cap only; no district or replacement roads",
		"hard_s":S,"feather_end_s":CAP_END,"pin_xyz":[tie.x,tie.y,tie.z],"feather_end_xyz":[far.x,far.y,far.z],
		"incoming_centre_grade_pct":grade,"end_cap_station":cap.station,"end_cap_inset_m":cap.inset_m,"cap_width_m":cap.width,
		"inner_cap_clearance_m":cap.terminal_clearance,"cap_footprint":footprint,"cap_rays":hit_count,"max_floor_error_mm":max_error*1000.,
		"draft_projection_witnesses":revision_rows,"draft_outside_local_slice":non_feather_rows,"draft_minus_old_range_mm":[smallest,biggest],
		"space_after_feather_before_hold_m":room,"next_hold_starts_s":first_downstream_hold,
		"space_after_own_feathers_m":admissible_hard_length,"stock_min_hard_span_m":4.,
		"cut_quad_count":generated.cuts.size(),"generated_triangles":parts,"nearby_owners":terminal_rows}
	t.free()
	finish(evidence)
