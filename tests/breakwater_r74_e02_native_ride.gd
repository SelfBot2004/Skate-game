extends SceneTree
## Real native SkateRider and four actual rendered wheels.
## No opt-in contact, no altered stock controller, no release implication.

const Rider := preload("res://scripts/rider.gd")
var west_s := 0.0
var east_s := 0.0
var half_width := 3.5
var scene: Node3D
var terrain: Node3D
var paving: StaticBody3D
var route_xz := PackedVector2Array()
var stations := PackedFloat32Array()
var outcomes: Array[Dictionary] = []
var issues: Array[String] = []
var center_method: StringName
var right_method: StringName
var guard_group: StringName
var unbraked_hold := false
var qa_contact_assist := false
var trace_contact_inputs := false
var trace_contact_grade := false
var trace_contact_motion := false

func _initialize() -> void:
	call_deferred("run")

func step() -> void:
	await physics_frame
	await process_frame

func run() -> void:
	var args := OS.get_cmdline_user_args()
	unbraked_hold = "--unbraked-hold" in args
	trace_contact_grade = "--trace-contact-grade" in args
	trace_contact_motion = "--trace-contact-motion" in args
	trace_contact_inputs = "--trace-contact-inputs" in args or trace_contact_grade
	if args.size()<7:
		printerr("required: scene center_method right_method pavement_node guard_group [start_s end_s or start_prop end_prop or vector_span -] [half_width] [--wide]")
		quit(2)
		return
	# Test-only opt-in; stock remains the default and is labelled separately.
	qa_contact_assist = OS.get_environment("E03_CONTACT_QA") == "1" and String(args[0]).get_file() in [
		"BreakwaterR74E03CentralRecoveredQA.tscn", "BreakwaterR74E03J17ApproachRecoveredQA.tscn",
	]
	if "--qa-e06-existing-contact" in args:
		if args[0] != "res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn" or args[3] != "E06WorkshopCarriageway/Collision":
			printerr("Existing-contact comparison is only supported for the exact E06 QA fixture.")
			quit(2)
			return
		qa_contact_assist = true
	var packed := load(args[0]) as PackedScene
	if packed == null:
		quit(2)
		return
	scene=packed.instantiate() as Node3D
	root.add_child(scene)
	for i in 3: await step()
	terrain=scene.get_node_or_null("R74Terrain") as Node3D
	center_method=args[1]
	right_method=args[2]
	guard_group=args[4]
	if terrain==null or not terrain.has_method(center_method) or not terrain.has_method(right_method):
		printerr("No exact surveyed center/normal in scene")
		quit(2)
		return
	paving=terrain.get_node_or_null(args[3]) as StaticBody3D
	if paving==null:
		printerr("No exact closed carriageway body")
		quit(2)
		return
	if args[5].ends_with("_span"):
		var span: Vector2 = terrain.get(args[5])
		west_s=span.x
		east_s=span.y
	elif args[5].ends_with("_spans") and args[6].is_valid_int():
		var spans: Array = terrain.get(args[5])
		var idx := int(args[6])
		if idx < 0 or idx >= spans.size():
			quit(2)
			return
		var span: Vector2 = spans[idx]
		west_s=span.x
		east_s=span.y
	else:
		west_s=float(args[5]) if args[5].is_valid_float() else float(terrain.get(args[5]))
		east_s=float(args[6]) if args[6].is_valid_float() else float(terrain.get(args[6]))
	half_width=float(args[7]) if args.size()>7 else 3.5
	if not is_finite(west_s) or not is_finite(east_s) or east_s-west_s<15.8 or half_width<1.2:
		printerr("Native coast/brake protocol requires at least 15.8m and road half width >=1.2m; actual: ",west_s,"–",east_s," half width ",half_width)
		quit(2)
		return
	var wide := "--wide" in args
	var spot := "--spot" in args
	var speeds := ([2.01,3.29,4.82,6.63] if wide else [2.17,3.32,4.82]) if not spot else [2.17,4.82]
	var lane_factors := [-.67,-.33,0.,.33,.67] if wide else [-.43,0.,.43]
	var missed_speeds := ([2.24,4.15,5.92] if wide else [2.24,4.15]) if not spot else [4.15]
	var missed_lanes := [-.64,0.,.64] if wide else [-.41,0.,.41]
	var station_count := ceili((east_s-west_s)*2.)
	for i in range(station_count+1):
		var s := lerpf(west_s,east_s,float(i)/station_count)
		stations.append(s)
		route_xz.append(xz(center(s)))
	for dir: float in [1.,-1.]:
		for speed: float in speeds:
			for factor: float in lane_factors:
				for kind: String in ["coast","brake"]:
					record(await ride(dir,speed,half_width*factor,kind))
		for speed: float in missed_speeds:
			for factor: float in missed_lanes:
				record(await ride(dir,speed,half_width*factor,"held"))
	var cap: Array[Dictionary]=[]
	for dir:float in [1.,-1.]:
		var at_end := east_s if dir>0 else west_s
		for lateral:float in [-half_width*.82,-half_width*.40,0.,half_width*.40,half_width*.82]:
			var h := cast(at(at_end-dir*1.18,lateral)+Vector3.UP*.63,extrapolate(at_end,dir*.70,lateral)+Vector3.UP*.63)
			var ok: bool = not h.is_empty() and h.collider.is_in_group(guard_group)
			cap.append({"station":at_end,"offset":lateral,"pass":ok,"body":body_label(h.collider) if not h.is_empty() else "missing"})
			if not ok: issues.append("physical terminal ray failed at %s/%s" % [at_end,lateral])
	print("CLOSED_SURVEYED_NATIVE_RIDE ",JSON.stringify({"trial_count":outcomes.size(),"trials":outcomes,
		"issues":issues,"physical_terminal_rays":cap,"scene":args[0],"stock_controller":not qa_contact_assist,"qa_contact_assist":qa_contact_assist,"wide":wide,"spot":spot,"survey_bounds_m":[west_s,east_s]}))
	quit(0 if issues.is_empty() else 1)

func record(r:Dictionary) -> void:
	outcomes.append(r)
	if not r.pass: issues.append(String(r.name)+": "+str(r.errors))

func xz(v:Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func center(s:float) -> Vector3:
	return terrain.call(center_method,clampf(s,west_s,east_s))

func at(s:float,u:float) -> Vector3:
	var v := center(s)
	var right: Vector2 = terrain.call(right_method,clampf(s,west_s,east_s))
	return v+Vector3(right.x*u,0,right.y*u)

func line_heading(s:float,dir:float) -> Vector3:
	var delta := center(s+.21)-center(s-.21)
	delta.y=0.
	return delta.normalized()*dir

func extrapolate(s:float, delta:float,u:float) -> Vector3:
	return at(s,u)+line_heading(s,1.)*delta

func closest(v:Vector3,expected:float) -> Vector2:
	var i0 := maxi(1,floori((expected-west_s)*2.)-10)
	var i1 := mini(route_xz.size()-1,ceili((expected-west_s)*2.)+10)
	var p := xz(v)
	var best := INF
	var ss := expected
	var side := 0.0
	for i in range(i0,i1+1):
		var a := route_xz[i-1]
		var d := route_xz[i]-a
		if d.length_squared()<.00001: continue
		var t := clampf((p-a).dot(d)/d.length_squared(),0.,1.)
		var q := p-(a+d*t)
		if q.length_squared()<best:
			best=q.length_squared()
			ss=lerpf(stations[i-1],stations[i],t)
			side=q.length()*signf(d.cross(q))
	return Vector2(ss,side)

func cast(a:Vector3,b:Vector3,skip:Array[RID]=[]) -> Dictionary:
	return scene.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(a,b,1,skip))

func ground(v:Vector3,up:float,down:float,skip:Array[RID]=[]) -> Dictionary:
	return cast(v+Vector3.UP*up,v+Vector3.UP*down,skip)

func body_label(n:Node) -> String:
	return String(n.get_parent().name) if n.name=="Collision" else String(n.name)

func ride(dir:float, speed:float, u:float, kind:String) -> Dictionary:
	var name := "%s %s %.2f side %+.2f" % [kind,"higher s" if dir>0 else "lower s",speed,u]
	var s := west_s+minf(10.,(east_s-west_s)*.22) if dir>0 else east_s-minf(10.,(east_s-west_s)*.22)
	if kind=="coast":
		s=lerpf(west_s,east_s,.41 if dir>0 else .59)
	if kind=="held":
		s=east_s-4.5 if dir>0 else west_s+4.5
	var start := at(s,u)
	var start_s := s
	var h := ground(start,4.,-4.)
	if h.is_empty() or h.collider!=paving:
		return {"name":name,"kind":kind,"pass":false,"errors":["no actual surveyed ground at start"]}
	var r := Rider.new()
	if qa_contact_assist:
		r.rolling_contact_surface = paving
	root.add_child(r)
	r.reset_at(h.position+Vector3.UP*.302)
	r.velocity=Vector3.ZERO
	for i in 24: await step()
	var err: Array[String] = []
	if not r.is_on_floor(): err.append("no stable floor on actual spawn")
	r.heading=line_heading(s,dir)
	r.velocity=r.heading.slide(h.normal).normalized()*speed
	var wheels: Array[MeshInstance3D] = []
	var tread: Array[PackedVector3Array] = []
	for tag in ["FL","FR","RL","RR"]:
		var w := r.find_child("skateboard_wheel_"+tag+"_mesh",true,false) as MeshInstance3D
		if w==null or w.mesh==null: continue
		wheels.append(w)
		var v := PackedVector3Array()
		for j in w.mesh.get_surface_count():
			v.append_array(w.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
		tread.append(v)
	if wheels.size()!=4: err.append("not four actual rendered wheels")
	var target := (s+dir*6.0) if kind=="coast" else (east_s-6.0 if dir>0 else west_s+6.0)
	var off_body: Dictionary = {}
	var side_contacts: Dictionary = {}
	var side_trace: Array[Dictionary] = []
	var guard := false
	var braking := false
	var stopped := false
	var crossed_goal := false
	var exterior := false
	var floor_losses := 0
	var trace: Array[Dictionary] = []
	var samples := 0
	var wheel_ray_misses := 0
	var gap_events := 0
	var max_tire := -INF
	var peak := 0.0
	var max_cross := 0.0
	var max_progress := 0.0
	var finish := r.global_position
	var braked_speed := -1.0
	var time_at_guard := -1
	var settled_guard_frames := 0
	var grade_trace: Array[Array] = []
	var motion_trace: Array[Array] = []

	# Explicit full-length trials need enough time to reach the braking
	# zone at the slowest test speed. All existing protocols stay fixed.
	var brake_ticks := 2300
	if kind=="brake" and "--full-span-time" in OS.get_cmdline_user_args():
		brake_ticks=maxi(brake_ticks,ceili(((east_s-west_s)/speed+7.)*60.))
	for i in (brake_ticks if kind=="brake" else 620):
		var p := closest(r.global_position,s)
		s=p.x
		var guide := at(s+dir*(1.14+.31*r.velocity.length()),u)-r.global_position
		guide.y=0.0
		var near_end := (east_s-s if dir>0 else s-west_s)<1.3
		if near_end and kind=="held": guide=line_heading(s,dir)
		if guide.length_squared()>.01:
			r.steer=clampf(r.heading.signed_angle_to(guide.normalized(),Vector3.UP)*2.25,-.80,.80)
		if kind=="coast" or (kind=="held" and guard and unbraked_hold): r.throttle=0.
		else: r.throttle=-1.0 if braking else (.13 if r.velocity.length()<speed-.025 else 0.)
		var before := r.global_position
		var was_grounded := r.is_on_floor()
		var prior_normal := r.get_floor_normal() if was_grounded else Vector3.ZERO
		var velocity_before := r.velocity
		var throttle_before := r.throttle
		await step()
		finish=r.global_position
		if not finish.is_finite():
			err.append("nonfinite native pose")
			break
		p=closest(finish,s)
		s=p.x
		peak=maxf(peak,r.velocity.length())
		max_cross=maxf(max_cross,absf(p.y))
		max_progress=maxf(max_progress,dir*(s-target))
		var end_point := at(east_s if dir>0 else west_s,u)
		var along_end := (finish-end_point).dot(line_heading(east_s if dir>0 else west_s,dir))
		if along_end>.18 or absf(p.y)>half_width-.235:
			exterior=true
			break
		var support := ground(finish,1.0,-1.6,[r.get_rid()])
		if support.is_empty(): off_body["no native ground"]=true
		elif support.collider!=paving: off_body[body_label(support.collider)]=true
		if trace_contact_motion:
			var v := r.velocity
			var axis := r.heading
			motion_trace.append([finish.x,finish.y,finish.z,v.x,v.y,v.z,
				axis.x,axis.y,axis.z,r.is_on_floor(),r.is_on_wall(),r.is_on_ceiling()])
		if trace_contact_grade:
			var slope_heading := line_heading(s,dir)
			var grade: Variant = -100.*support.normal.dot(slope_heading)/support.normal.y if not support.is_empty() and support.normal.y>.5 else null
			# One observational record per native step; no changes to controller inputs.
			grade_trace.append([i,s,int(r.is_on_floor()),int(was_grounded),
				int(throttle_before<0.),grade,int(not support.is_empty() and support.collider==paving),
				1000.*(finish.y-before.y)])
		if not r.is_on_floor():
			floor_losses+=1
			if OS.get_environment("E03_DEBUG_DRAW_QA") == "1" and str(center_method).begins_with("e03_"):
				draw_floor_witness(r, finish, support, i, s)
			if trace.size()<600:
				trace.append({"tick":i,"station":s,"side":p.y,"xyz":[finish.x,finish.y,finish.z],
					"support":body_label(support.collider) if not support.is_empty() else "missing",
					"capsule_sweep":capsule(r)})
				if trace_contact_inputs:
					var move := finish-before
					trace.back()["contact_inputs"] = {
						"brake_applied": throttle_before<0., "previous_floor":was_grounded,
						"previous_floor_normal_y":prior_normal.y,
						"previous_speed_mps":velocity_before.length(),
						"previous_velocity_y_mps":velocity_before.y,
						"current_velocity_y_mps":r.velocity.y,
						"world_vertical_travel_mm":1000.*move.y,
						"prior_plane_normal_travel_mm":1000.*move.dot(prior_normal) if was_grounded else null,
						"wall":r.is_on_wall(), "ceiling":r.is_on_ceiling(),
					}
		if i%4==0 and wheels.size()==4:
			var hits := 0
			var closest_tread := INF
			for j in wheels.size():
				var w := wheels[j]
				var o := ground(w.global_position,.26,-.46,[r.get_rid()])
				if o.is_empty():
					wheel_ray_misses+=1
					continue
				hits+=1
				var plane: Vector3 = w.global_basis.transposed()*o.normal
				var plane_p := w.to_local(o.position)
				for a: Vector3 in tread[j]:
					closest_tread=minf(closest_tread,1000.*plane.dot(a-plane_p))
			if hits==4:
				samples+=1
				max_tire=maxf(max_tire,closest_tread)
				gap_events+=int(closest_tread>5.0)
		for j in r.get_slide_collision_count():
			var col := r.get_slide_collision(j)
			if col.get_normal().y<.70:
				var who := col.get_collider() as Node
				side_contacts[body_label(who)]=true
				if side_trace.size()<30:
					var sn := col.get_normal()
					var cp := col.get_position()
					side_trace.append({"station":s,"tick":i,"owner":body_label(who),"normal":[sn.x,sn.y,sn.z],"position":[cp.x,cp.y,cp.z]})
				if who.is_in_group(guard_group):
					guard=true
					if time_at_guard<0: time_at_guard=i
		crossed_goal=crossed_goal or dir*(s-target)>=0.
		if kind=="brake" and crossed_goal and not braking:
			braking=true
			braked_speed=r.velocity.length()
		if kind=="held" and guard:
			if unbraked_hold:
				settled_guard_frames = settled_guard_frames+1 if r.velocity.length()<.1 and r.is_on_floor() else 0
				if settled_guard_frames >= 18:
					stopped=true
					break
			else:
				braking=true
		if braking and r.velocity.length()<.1 and r.is_on_floor():
			stopped=true
			break
		if kind=="coast" and crossed_goal:
			break
	var margin := east_s-s if dir>0 else s-west_s
	r.queue_free()
	await step()
	if exterior: err.append("capsule left guarded carriageway envelope")
	if not off_body.is_empty(): err.append("support left exact surveyed carriageway body")
	if floor_losses: err.append("unexpected independently measured native floor losses")
	if wheel_ray_misses or gap_events or samples<8: err.append("actual board wheel support gate failed")
	if peak>11.5: err.append("closed test overspeed")
	if kind=="coast" and not crossed_goal: err.append("did not coast entire 6m native segment")
	if kind!="coast" and not stopped: err.append("failed actual grounded stop")
	if kind!="held" and not side_contacts.is_empty(): err.append("unexpected sideways or terminal collision")
	if kind=="brake" and margin<3.25: err.append("did not retain minimum 3.25m stopping margin")
	if kind=="held" and (not guard or margin<.20): err.append("missed endpoint did not stop at real held barrier")
	var result := {"name":name,"kind":kind,"pass":err.is_empty(),"errors":err,"stopped":stopped,
		"goal_reached":crossed_goal,"guard_contact":guard,"side_contacts":side_contacts.keys(),"side_trace":side_trace,
		"peak_mps":peak,"speed_at_brake_mps":braked_speed,"start_s":start_s,
		"last_xyz":[finish.x,finish.y,finish.z],"end_s":s,"stop_margin_m":margin,
		"cross_track_m":max_cross,"passed_target_m":max_progress,"guard_tick":time_at_guard,
		"settled_guard_frames":settled_guard_frames,"unbraked_hold":unbraked_hold,
		"off_body":off_body.keys(),"floor_losses":floor_losses,"loss_trace":trace,
		"wheel_samples":samples,"wheel_ray_misses":wheel_ray_misses,
		"all_tires_over_5mm":gap_events,"worst_nearest_tire_mm":max_tire if is_finite(max_tire) else null}
	if trace_contact_grade:
		result["contact_grade_ticks"]=grade_trace
	if trace_contact_motion:
		result["contact_motion_ticks"]=motion_trace
	return result

func capsule(r:SkateRider) -> Dictionary:
	var query := PhysicsTestMotionParameters3D.new()
	query.from=r.global_transform
	query.margin=r.safe_margin
	for d:float in [3.,6.,12.,25.]:
		query.motion=Vector3.DOWN*d*.001
		var result := PhysicsTestMotionResult3D.new()
		if PhysicsServer3D.body_test_motion(r.get_rid(),query,result):
			return {"sweep_mm":d,"travel_mm":1000.*result.get_travel().length(),
				"floor":body_label(result.get_collider()),"normal_y":result.get_collision_normal().y}
	return {"sweep_mm":25.,"missing":true}

## Optional overlays only. Geometry and controller state are read, never changed.
func draw_floor_witness(r: SkateRider, finish: Vector3, support: Dictionary, tick: int, station: float) -> void:
	if not Engine.has_singleton("DebugDraw3D"):
		push_error("E03_DEBUG_DRAW_QA needs the DebugDraw3D GDExtension")
		quit(2)
		return
	var dd: Object = Engine.get_singleton("DebugDraw3D")
	var terminal_contacts := 0
	var side_contacts := 0
	for idx in r.get_slide_collision_count():
		var col := r.get_slide_collision(idx)
		if col.get_normal().y < 0.70:
			side_contacts += 1
			var collider := col.get_collider() as Node
			if collider != null and collider.is_in_group(guard_group):
				terminal_contacts += 1
			var position := col.get_position()
			dd.call("draw_line", position, position + col.get_normal() * 0.5, Color.CORAL, 8.0)
	var marker_color := Color.ORANGE if terminal_contacts > 0 else Color.MAGENTA
	dd.call("draw_line", finish, finish + Vector3.UP * 1.2, marker_color, 8.0)
	if not support.is_empty():
		var hit: Vector3 = support.position
		var normal: Vector3 = support.normal
		dd.call("draw_line", hit, hit + normal * 0.4, Color.CYAN if support.collider == paving else Color.RED, 8.0)
	print("E03_DEBUG_DRAW_WITNESS ", JSON.stringify({"tick":tick, "station":station,
		"terminal_contacts":terminal_contacts, "side_contacts":side_contacts,
		"same_pavement":not support.is_empty() and support.collider==paving}))
