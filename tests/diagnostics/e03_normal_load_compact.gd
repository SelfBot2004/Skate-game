extends SceneTree
const Road=preload("res://examples/breakwater_r74/terrain/e03_central_recovered.gd")
const Stock=preload("res://scripts/rider.gd")
func _initialize()->void:
	run.call_deferred()
func tick()->void:
	await physics_frame
	await process_frame
func ray(p:Vector3, skip:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1,skip))
func run()->void:
	var road:=Road.new()
	road.grid=road.load_json(road.TERRAIN).get("grid",{})
	if not road._e03_central_prepare():
		quit(2)
		return
	var span:=Vector2(140.25,176.5)
	var geo:Dictionary=road._e03_central_build(span)
	var faces:PackedVector3Array=geo.parts.Carriageway.faces
	if faces.size()!=3564:
		quit(2)
		return
	var body:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	var asphalt:=ConcavePolygonShape3D.new()
	asphalt.set_faces(faces)
	cs.shape=asphalt
	body.add_child(cs)
	root.add_child(body)
	for i in 3:await tick()
	var s0:=span.x+4.5
	var h:=ray(road._e03_central_xyz(s0,0.,span))
	var straight:Vector3=road.e03_central_center_at(s0-.21)-road.e03_central_center_at(s0+.21)
	straight.y=0.
	straight=straight.normalized()
	var rows:Array=[]
	for mode:String in ["stock","normal_load_default_snap","normal_load_min_snap_margin","normal_load_shallow_witness"]:
		OS.set_environment("E03_NORMAL_MODE",mode)
		var r:CharacterBody3D=Stock.new() if mode=="stock" else load("res://tests/diagnostics/e03_normal_load_candidate.gd").new()
		root.add_child(r)
		r.reset_at(h.position+Vector3.UP*.302)
		for i in 24:await tick()
		var stable:=r.is_on_floor()
		r.heading=straight
		r.velocity=straight.slide(h.normal).normalized()*4.15
		var start:=r.global_position
		var flags:Array=[]
		var support:=0
		var direct_floor:=0
		var no_direct_floor:=0
		for i in 52:
			var s:=s0-(r.global_position-start).dot(straight)
			var guide:Vector3=road._e03_central_xyz(s-1.14-.31*r.velocity.length(),0.,span)-r.global_position
			guide.y=0.
			if s-span.x<1.3: guide=straight
			if guide.length_squared()>.01:r.steer=clampf(r.heading.signed_angle_to(guide.normalized(),Vector3.UP)*2.25,-.8,.8)
			r.throttle=.13 if r.velocity.length()<4.125 else 0.
			var was:=r.is_on_floor()
			await tick()
			if was and not r.is_on_floor(): flags.append(i)
			if r.is_on_floor():
				var direct:=false
				for j in r.get_slide_collision_count():
					var hit:=r.get_slide_collision(j)
					for k in hit.get_collision_count():
						if hit.get_collider(k)==body and hit.get_normal(k).dot(Vector3.UP)>=cos(r.floor_max_angle):
							direct=true
				if direct:direct_floor+=1
				else:no_direct_floor+=1
			var beneath:=ray(r.global_position,[r.get_rid()])
			if not beneath.is_empty() and beneath.collider==body:support+=1
		rows.append({"arm":mode,"flags":flags,"sole_support":support,"stock_reported_direct_floor_ticks":direct_floor,"floor_ticks_without_reported_direct_hit":no_direct_floor,"stable":stable,
		             "progress_m":(r.global_position-start).dot(straight)})
		r.queue_free()
		for i in 3:await tick()
	road.free()
	print("E03_REAL_NORMAL_LOAD "+JSON.stringify({"scope":"actual source asphalt only, no guard or mounted route; 52 pre-terminal steps","native_triangles":faces.size()/3,"arms":rows}))
	quit(0)
