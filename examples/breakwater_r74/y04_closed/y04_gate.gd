extends SceneTree
var count := 0
var bad: Array = []

func _initialize() -> void:
	call_deferred("_run")

func ck(ok:bool, label:Variant) -> void:
	count += 1
	if not ok: bad.append(label)

func half(p: Vector2, size: Vector2) -> Rect2:
	return Rect2(p-size*.5,size)

func _run() -> void:
	var src: String = get_script().resource_path.get_base_dir().path_join("Y04ClosedWorkshop.tscn")
	var view = load(src).instantiate()
	root.add_child(view)
	var t = view.get_node("Y04Terrain")
	var d = view.get_node("WorkshopDressing")
	ck(t.survey_ok and t.generated and d.installed,"world preflight")
	var body := t.get_node_or_null("WorkshopApronSurface") as StaticBody3D
	if body==null or not d.installed:
		print(JSON.stringify({"checks":count,"failures":bad}))
		quit(1)
		return
	await physics_frame
	await physics_frame
	var state := root.world_3d.direct_space_state
	var world_ok := is_finite(hit_y(state,-112,215,1))
	ck(world_ok and body.collision_layer==1,"normal world pavement")
	var gate_centre := Vector3(-89.22,t.macro(-89.22,215.0)+1.2,215.0)
	var gate_hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(gate_centre+Vector3.RIGHT,gate_centre-Vector3.RIGHT,1))
	ck(not gate_hit.is_empty() and String(gate_hit.collider.name).begins_with("LockedGateLeaf"),"normal world locked gate")
	body.collision_layer=2
	for extra in d.find_children("*","StaticBody3D",true,false):
		extra.collision_layer=4
	for shell in view.get_node("Architecture").find_children("*","StaticBody3D",true,false):
		shell.collision_layer=4
	await physics_frame
	await physics_frame
	var floor_max := 0.0
	var seam_max := 0.0
	var ymin := INF
	var ymax := -INF
	for i in 53:
		var x := lerpf(-133.99,-89.01,float(i)/52.0)
		for j in 48:
			var z := lerpf(211.01,252.99,float(j)/47.0)
			var y := hit_y(state,x,z,2)
			var err := absf(y-t.macro(x,z))
			floor_max=maxf(floor_max,err)
			ymin=minf(ymin,y)
			ymax=maxf(ymax,y)
			ck(err<.002 and is_inf(hit_y(state,x,z,1)),["single floor",x,z,err])
	for i in 65:
		var z := lerpf(211.01,252.99,float(i)/64.)
		for x in [-134.0,-89.0]:
			var u := 1.0 if x < -130 else -1.0
			var delta := absf(hit_y(state,x+u*.002,z,2)-hit_y(state,x-u*.002,z,1))
			seam_max=maxf(seam_max,delta)
			ck(delta<.002 and is_inf(hit_y(state,x+u*.002,z,1)),["side seam",x,z,delta])
	for i in 70:
		var x := lerpf(-133.99,-89.01,float(i)/69.)
		for z in [211.0,253.0]:
			var u := 1.0 if z < 220 else -1.0
			var delta := absf(hit_y(state,x,z+u*.002,2)-hit_y(state,x,z-u*.002,1))
			seam_max=maxf(seam_max,delta)
			ck(delta<.002 and is_inf(hit_y(state,x,z+u*.002,1)),["end seam",x,z,delta])
	var mats := []
	var clear: Array[Rect2]=[]
	for b in d.plan.clear_internal_xz:
		clear.append(t.from_bounds(b))
	var placements:=0
	var feet_gap_max := 0.0
	for p in d.plan.parts:
		var prop := d.get_node_or_null(p[0]) as StaticBody3D
		ck(prop!=null,["object",p[0]])
		if prop==null: continue
		var a: Rect2 = prop.get_meta("survey_rect_xz")
		var sh := prop.get_child(0) as CollisionShape3D
		var box := sh.shape as BoxShape3D
		var real := half(Vector2(prop.position.x,prop.position.z),Vector2(box.size.x,box.size.z))
		ck(a.position.distance_to(real.position)<.0001 and a.size.distance_to(real.size)<.0001,["actual footprint",p[0]])
		ck(t.ROOM.encloses(a.grow(.35)),["yard contains",p[0]])
		for clear_rect in clear+mats:
			ck(not clear_rect.intersects(a.grow(.12)),["clearance",p[0],a,clear_rect])
		var y0 := hit_y(state,prop.position.x,prop.position.z,2)
		var delta := y0-prop.position.y
		feet_gap_max=maxf(feet_gap_max,absf(delta))
		ck(delta>=-.001 and delta<.05,["sits on grade",p[0],delta])
		mats.append(a)
		placements+=1
	# Perimeter closed: test from the center strip without beginning inside a fixture.
	var boundary_count := 0
	for i in 80:
		var z := lerpf(211.35,252.65,float(i)/79.)
		for h in [.4,1.25,2.2]:
			for x in [-133.82,-89.22]:
				var o := Vector3(x,t.macro(x,z)+h,z)
				var ray := PhysicsRayQueryParameters3D.create(o-Vector3.RIGHT*.24,o+Vector3.RIGHT*.24,4)
				var r := state.intersect_ray(ray)
				ck(not r.is_empty(),["east west barrier",x,z,h])
				boundary_count+=1
	for i in 80:
		var x := lerpf(-133.69,-89.35,float(i)/79.)
		for h in [.4,1.25,2.2]:
			for z in [211.22,252.78]:
				var o := Vector3(x,t.macro(x,z)+h,z)
				var r := state.intersect_ray(PhysicsRayQueryParameters3D.create(o-Vector3.BACK*.24,o+Vector3.BACK*.24,4))
				ck(not r.is_empty(),["north south barrier",x,z,h])
				boundary_count+=1
	# A 5.5m long, 2.2m wide maintenance-body envelope (not an HGV or swept certification).
	var van := BoxShape3D.new()
	van.size = Vector3(5.5,2.5,2.2)
	var trial := [Vector2(-94,215),Vector2(-112,215),Vector2(-112,229),Vector2(-102,229),Vector2(-102,239)]
	var moves:=0
	var ground: float = t.macro(-105,223)+1.37
	for i in range(trial.size()-1):
		var a: Vector2 = trial[i]
		var b: Vector2 = trial[i+1]
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = van
		query.transform = Transform3D(Basis.IDENTITY,Vector3(a.x,ground,a.y))
		query.motion = Vector3(b.x-a.x,0,b.y-a.y)
		query.collision_mask = 7
		var h := state.cast_motion(query)
		ck(h[0]>.999 and state.intersect_shape(query).is_empty(),["internal clear volume",i,h])
		moves+=1
	print(JSON.stringify({"checks":count,"failure_count":bad.size(),"first_errors":bad.slice(0,8),"approx_native_grade_range_m":[ymin,ymax],"max_seam_error_m":seam_max,"max_surface_error_m":floor_max,"max_placement_sink_m":feet_gap_max,"prop_assemblies":placements,"boundary_rays":boundary_count,"internal_envelope_sweeps":moves,"locked_entry":true,"status":"held closed fixture only"}))
	quit(0 if bad.is_empty() else 1)

func hit_y(state: PhysicsDirectSpaceState3D,x:float,z:float,mask:int)->float:
	var y:=Vector3(x,4,z)
	var q:=PhysicsRayQueryParameters3D.create(y,y-Vector3.UP*7,mask)
	var r:=state.intersect_ray(q)
	return r.position.y if not r.is_empty() else INF
