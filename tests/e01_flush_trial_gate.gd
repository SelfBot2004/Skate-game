extends SceneTree
const ENTRY := "res://examples/breakwater_r74/east_grade_trial/ClosedE01FlushTrialQA.tscn"
const ID := "E01FlushTest"
const FIRST := 68.50
const LAST := 87.75
const HALF := 3.65
const LIMIT := .008
var checks := 0
var errors := []

func _initialize() -> void:
	run.call_deferred()

func demand(value: bool, message: Variant) -> void:
	checks += 1
	if not value: errors.append(message)

func point_at(t: Node, s: float, u: float) -> Vector3:
	var c: Vector3 = t.batch_center_at(ID,s)
	var n: Vector2 = t.batch_right_at(ID,s)
	return Vector3(c.x+u*n.x,t.batch_surface_y(ID,s,u),c.z+u*n.y)

func ray(a: Vector3,b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a,b,1)
	q.hit_back_faces = false
	return root.world_3d.direct_space_state.intersect_ray(q)

func run() -> void:
	var s: Node3D = load(ENTRY).instantiate()
	root.add_child(s)
	for i in 30: await physics_frame
	var t := s.get_node("R74Terrain")
	var h := s.get_node("RoadBatchHolds")
	var row: Dictionary = t._batch_by_id.get(ID,{})
	demand(t.batch_rejected.is_empty(),["native rejects",t.batch_rejected])
	demand(not row.is_empty(),"one approved E01 trial")
	if row.is_empty():
		print("E01_FLUSH ",JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	demand(row.width_m==7.3 and is_equal_approx(row.left_cut_m,3.78) and is_equal_approx(row.right_cut_m,3.78),
		"full survey width and exact flush scope")
	demand(h.closed_ready and h.installed.size()==t.road_rows.size()*2,"all legacy and new native caps")
	var max_delta := 0.
	var max_edge_delta := 0.
	var grade_min := INF
	var grade_max := -INF
	var grade_long := 0.
	var floor_count := 0
	var edge_count := 0
	var n := ceili((LAST-FIRST-1.)/.10)
	for j in n+1:
		var at := lerpf(FIRST+.50,LAST-.50,float(j)/n)
		var hi := point_at(t,at,0.)
		var prev := point_at(t,at-.05,0.)
		var next := point_at(t,at+.05,0.)
		grade_long = maxf(grade_long,absf(next.y-prev.y)/.10)
		for u: float in [-HALF,HALF]:
			var edge := point_at(t,at,u)
			var grade := (hi.y-edge.y)/HALF
			grade_min = minf(grade_min,grade)
			grade_max = maxf(grade_max,grade)
			demand(grade>=.013 and grade<=.027,["finite gravity drainage camber",at,u,grade])
		for u: float in [-3.58,-2.40,-1.20,-.28,0.,.28,1.20,2.40,3.58]:
			var p := point_at(t,at,u)
			var result := ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var region := String(result.collider.get_parent().name) if not result.is_empty() else ""
			var d := absf(result.position.y-p.y) if not result.is_empty() else INF
			demand(region==ID+"Carriageway" and d<=LIMIT,["short floor ray",at,u,region,d])
			if is_finite(d): max_delta = maxf(max_delta,d)
			floor_count += 1
		for u: float in [-3.795,-3.765,3.765,3.795]:
			var p := point_at(t,at,u)
			var hit := ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var d := absf(hit.position.y-p.y) if not hit.is_empty() else INF
			demand(d<=.003,["seam to original grade",at,u,d])
			if is_finite(d): max_edge_delta = maxf(max_edge_delta,d)
			edge_count += 1
	var caps := []
	var cap_count := 0
	for cap_name: String in [ID+"StartHold",ID+"EndHold"]:
		var spec: Dictionary = h.installed.get(cap_name,{})
		demand(not spec.is_empty(),["physical cap installed",cap_name])
		if spec.is_empty():continue
		var poly := []
		for p: Vector2 in spec.footprint:poly.append([p.x,p.y])
		caps.append(poly)
		for j in 9:
			var q: Vector2=spec.xz+spec.axis*((float(j)/8.-.5)*float(spec.width)*.90)
			var tang := Vector2(spec.axis.y,-spec.axis.x)
			var p := Vector3(q.x,float(spec.bottom)+.61,q.y)
			for dir: float in [-1.,1.]:
				var step := Vector3(tang.x,0.,tang.y)*(.25*dir)
				var hit := ray(p+step,p-step)
				demand(not hit.is_empty() and hit.collider==spec.body,["bidirectional physical cap",cap_name,j,dir])
				cap_count += 1
	var cut := []
	var old := []
	var seen := {}
	var candidate_bounds := Rect2()
	var stations: Array = t._batch_stations(row,Vector2(FIRST,LAST))
	var verts := []
	for k in range(1,stations.size()):
		var q: Array = [_batch_exact(t,row,stations[k-1],3.78),_batch_exact(t,row,stations[k-1],-3.78),
			_batch_exact(t,row,stations[k],-3.78),_batch_exact(t,row,stations[k],3.78)]
		verts.append(q)
	for cell: Array in t._batch_bins.values():
		for e: Dictionary in cell:
			var sig: String = str(e.verts)
			if sig in seen:continue
			seen[sig]=true
			var poly := []
			for p: Vector3 in e.verts: poly.append([p.x,p.z])
			var is_trial := verts.any(func(c: Array):return c.all(func(p: Vector3):return p in e.verts))
			if is_trial:
				cut.append(poly)
				candidate_bounds = candidate_bounds.merge(e.bounds) if cut.size()>1 else e.bounds
			else:old.append(poly)
	demand(cut.size()==verts.size(),"every expected cut quad exists in live terrain")
	var export := OS.get_environment("E01_FLUSH_FOOTPRINT")
	if not export.is_empty():
		var file := FileAccess.open(export,FileAccess.WRITE)
		demand(file!=null,"exact native footprint export")
		if file!=null:file.store_string(JSON.stringify({"cut":cut,"caps":caps,"prior_batch_cut":old,"bounds":[candidate_bounds.position.x,candidate_bounds.position.y,candidate_bounds.end.x,candidate_bounds.end.y]}))
	print("E01_FLUSH ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"errors":errors.slice(0,24),
		"survey_s_m":[FIRST,LAST],"native_metres":t.stats.get("batch_length_m"),"cap_rays":cap_count,"floor_rays":floor_count,"native_edge_rays":edge_count,
		"max_floor_delta_mm":max_delta*1000.,"max_edge_delta_mm":max_edge_delta*1000.,"camber_pct":[grade_min*100.,grade_max*100.],"max_longitudinal_grade_pct":grade_long*100.}))
	quit(int(not errors.is_empty()))

func _batch_exact(t: Node,row:Dictionary,s:float,u:float) -> Vector3:
	return t._batch_xyz(row,s,u,Vector2(FIRST,LAST))
