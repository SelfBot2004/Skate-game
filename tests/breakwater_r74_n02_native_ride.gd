extends SceneTree
## Actual Godot rider and wheels. No rails, spawned geometry, changed
## controller policies, threshold edits, or implied access release.

const Rider := preload("res://scripts/rider.gd")
const DEFAULT_SCENE := "res://examples/breakwater_r74/BreakwaterR74N02QA.tscn"
var west_s := 0.0
var east_s := 0.0
const HALF := 3.5
var scene: Node3D
var terrain: Node3D
var paving: StaticBody3D
var route_xz := PackedVector2Array()
var stations := PackedFloat32Array()
var outcomes: Array[Dictionary] = []
var issues: Array[String] = []
var exact_paved_body_capsule_study := false

func _initialize() -> void:
	call_deferred("run")

func step() -> void:
	await physics_frame
	await process_frame

func run() -> void:
	var path := DEFAULT_SCENE
	var modes: Array[String] = ["coast","brake","held"]
	for arg: String in OS.get_cmdline_user_args():
		if arg=="--capsule-study": exact_paved_body_capsule_study=true
		elif arg.begins_with("res://"): path=arg
		elif arg.begins_with("--mode="):
			modes.assign(arg.get_slice("=",1).split(","))
		else:
			printerr("unexpected argument ",arg)
			quit(2)
			return
	var packed := load(path) as PackedScene
	if packed==null:
		quit(2)
		return
	scene=packed.instantiate() as Node3D
	root.add_child(scene)
	for i in 3: await step()
	terrain=scene.get_node_or_null("R74Terrain") as Node3D
	if terrain==null or not terrain.has_method("n02_center_at") or not terrain.has_method("n02_right_at"):
		printerr("No external N02 grade API in the loaded scene")
		quit(2)
		return
	paving=terrain.get_node_or_null("N02Carriageway/Collision") as StaticBody3D
	if paving==null:
		printerr("Real N02 pavement body does not exist")
		quit(2)
		return
	west_s = float(terrain.get("n02_start_s"))
	east_s = float(terrain.get("n02_end_s"))
	if not is_finite(west_s) or not is_finite(east_s) or west_s < 74.9 or east_s > 138.1 or east_s-west_s<53.0:
		printerr("Invalid surveyed held N02 span ",west_s," ",east_s)
		quit(2)
		return
	var station_count := ceili((east_s-west_s)*2.)
	for i in range(station_count+1):
		var s := lerpf(west_s,east_s,float(i)/station_count)
		stations.append(s)
		route_xz.append(xz(center(s)))
	for shift: float in [1.,-1.]:
		for speed: float in [2.75,4.40]:
			for side: float in [-1.25,0.,1.25]:
				for kind: String in ["coast","brake"]:
					if kind in modes: record(await ride(shift,speed,side,kind))
		if "held" in modes:
			for speed: float in [2.50,4.10]:
				for side: float in [-1.20,1.20]:
					record(await ride(shift,speed,side,"held"))
	var ray_rows: Array[Dictionary] = []
	if "held" in modes:
		for dir: float in [1.,-1.]:
			for lateral: float in [-2.85,-1.20,0.,1.20,2.85]:
				var outer := east_s if dir>0 else west_s
				var inside := at(outer-dir*1.18,lateral)+Vector3.UP*.63
				var past := extrapolate(outer,dir*.70,lateral)+Vector3.UP*.63
				var h := cast(inside,past)
				var nm := body_label(h.collider) if not h.is_empty() else "missing"
				var ok: bool = not h.is_empty() and h.collider.is_in_group(&"n02_terminal_guard")
				ray_rows.append({"direction":dir,"u":lateral,"body":nm,"pass":ok})
				if not ok: issues.append("missing physical terminal at %.2f side %.2f" % [dir,lateral])
	print("N02_NATIVE_RIDE ",JSON.stringify({"scene":path,"modes":modes,"trials":outcomes,
		"issues":issues,"terminal_rays":ray_rows,"survey_bounds_m":[west_s,east_s],"roll_assist":exact_paved_body_capsule_study}))
	quit(0 if issues.is_empty() else 1)

func record(r:Dictionary) -> void:
	outcomes.append(r)
	if not r.pass: issues.append(String(r.name)+": "+str(r.errors))

func xz(v:Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func center(s:float) -> Vector3:
	return terrain.n02_center_at(clampf(s,west_s,east_s))

func at(s:float,u:float) -> Vector3:
	var v := center(s)
	var right: Vector2 = terrain.n02_right_at(clampf(s,west_s,east_s))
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
	var s := west_s+10.0 if dir>0 else east_s-10.0
	if kind=="coast":
		s=98.0 if dir>0 else 104.0
	if kind=="held":
		s=east_s-4.5 if dir>0 else west_s+4.5
	var start := at(s,u)
	var start_s := s
	var h := ground(start,4.,-4.)
	if h.is_empty() or h.collider!=paving:
		return {"name":name,"kind":kind,"pass":false,"errors":["no actual N02 ground at start"]}
	var r := Rider.new()
	root.add_child(r)
	if exact_paved_body_capsule_study:
		r.rolling_contact_surface=paving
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
	for i in (2300 if kind=="brake" else 620):
		var p := closest(r.global_position,s)
		s=p.x
		var guide := at(s+dir*(1.14+.31*r.velocity.length()),u)-r.global_position
		guide.y=0.0
		var near_end := (east_s-s if dir>0 else s-west_s)<1.3
		if near_end and kind=="held": guide=line_heading(s,dir)
		if guide.length_squared()>.01:
			r.steer=clampf(r.heading.signed_angle_to(guide.normalized(),Vector3.UP)*2.25,-.80,.80)
		if kind=="coast": r.throttle=0.
		else: r.throttle=-1.0 if braking else (.13 if r.velocity.length()<speed-.025 else 0.)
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
		if along_end>.18 or absf(p.y)>HALF-.235:
			exterior=true
			break
		var support := ground(finish,1.0,-1.6,[r.get_rid()])
		if support.is_empty(): off_body["no native ground"]=true
		elif support.collider!=paving: off_body[body_label(support.collider)]=true
		if not r.is_on_floor():
			floor_losses+=1
			if trace.size()<60:
				trace.append({"tick":i,"station":s,"side":p.y,"xyz":[finish.x,finish.y,finish.z],
					"support":body_label(support.collider) if not support.is_empty() else "missing",
					"capsule_sweep":capsule(r)})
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
				if who.is_in_group(&"n02_terminal_guard"):
					guard=true
					if time_at_guard<0: time_at_guard=i
		crossed_goal=crossed_goal or dir*(s-target)>=0.
		if kind=="brake" and crossed_goal and not braking:
			braking=true
			braked_speed=r.velocity.length()
		if kind=="held" and guard: braking=true
		if braking and r.velocity.length()<.1 and r.is_on_floor():
			stopped=true
			break
		if kind=="coast" and crossed_goal:
			break
	var margin := east_s-s if dir>0 else s-west_s
	r.queue_free()
	await step()
	if exterior: err.append("capsule left guarded carriageway envelope")
	if not off_body.is_empty(): err.append("support left exact N02 carriageway body")
	if floor_losses: err.append("unexpected independently measured native floor losses")
	if wheel_ray_misses or gap_events or samples<8: err.append("actual board wheel support gate failed")
	if peak>11.5: err.append("closed test overspeed")
	if kind=="coast" and not crossed_goal: err.append("did not coast entire 6m native segment")
	if kind!="coast" and not stopped: err.append("failed actual grounded stop")
	if kind!="held" and not side_contacts.is_empty(): err.append("unexpected sideways or terminal collision")
	if kind=="brake" and margin<3.25: err.append("did not retain minimum 3.25m stopping margin")
	if kind=="held" and (not guard or margin<.20): err.append("missed endpoint did not stop at real held barrier")
	return {"name":name,"kind":kind,"pass":err.is_empty(),"errors":err,"stopped":stopped,
		"goal_reached":crossed_goal,"guard_contact":guard,"side_contacts":side_contacts.keys(),
		"peak_mps":peak,"speed_at_brake_mps":braked_speed,"start_s":start_s,
		"last_xyz":[finish.x,finish.y,finish.z],"end_s":s,"stop_margin_m":margin,
		"cross_track_m":max_cross,"passed_target_m":max_progress,"guard_tick":time_at_guard,
		"off_body":off_body.keys(),"floor_losses":floor_losses,"loss_trace":trace,
		"wheel_samples":samples,"wheel_ray_misses":wheel_ray_misses,
		"all_tires_over_5mm":gap_events,"worst_nearest_tire_mm":max_tire if is_finite(max_tire) else null}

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
