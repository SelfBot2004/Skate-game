extends SceneTree
## Closed K3-16 bend: actual rider inputs and wheel/guard contacts.
## No generated test geometry, route resets during a trial, or floor flag edits.
const Rider := preload("res://scripts/rider.gd")
const BASE := "res://examples/breakwater_r74/BreakwaterR74BendQA.tscn"
const ROLLING := &"k316_north_rolling_contact_qa"
const WIDTH := 1.75
const SPEED_LIMIT := 2.778
var scene: Node3D
var terrain: Node3D
var span: float
var points := PackedVector2Array()
var stations := PackedFloat32Array()
var lines: Array[Dictionary] = []
var issues: Array[String] = []
var isolated_bend_capsule_experiment := false
var current_bend_body: StaticBody3D
var weld_bend_collision_experiment := false

func _initialize() -> void:
	call_deferred("run")

func frame() -> void:
	await physics_frame
	await process_frame

func xz(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func ray(p: Vector3, from_y: float, to_y: float, skip: Array[RID] = []) -> Dictionary:
	return scene.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p+Vector3.UP*from_y,p+Vector3.UP*to_y,1,skip))

func ctr(s: float) -> Vector3:
	if s < 0.0:
		return terrain.bend_center_at(0.0)+Vector3(0,0,-s)
	if s > span:
		return terrain.bend_center_at(span)+tangent(span)*(s-span)
	return terrain.bend_center_at(s)

func tangent(s: float) -> Vector3:
	var a: Vector3 = terrain.bend_center_at(clampf(s-.08,0.0,span))
	var b: Vector3 = terrain.bend_center_at(clampf(s+.08,0.0,span))
	return Vector3(b.x-a.x,0,b.z-a.z).normalized() if not a.is_equal_approx(b) else Vector3.FORWARD

func position_at(s: float, offset: float) -> Vector3:
	return ctr(s)+tangent(s).cross(Vector3.UP)*offset

func project(p: Vector3) -> Vector2:
	var q := xz(p)
	var best := INF
	var at := 0.0
	var side := 0.0
	for j in range(1,points.size()):
		var a := points[j-1]
		var t := points[j]-a
		var f := clampf((q-a).dot(t)/t.length_squared(),0,1)
		var v := q-(a+t*f)
		if v.length_squared() < best:
			best = v.length_squared()
			at = lerpf(stations[j-1],stations[j],f)
			side = v.length()*signf(t.cross(v))
	return Vector2(at,side)

func name_of(c: Node) -> String:
	return String(c.get_parent().name) if c.name == "Collision" else String(c.name)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := args[0] if not args.is_empty() and args[0].begins_with("res://") else BASE
	isolated_bend_capsule_experiment=args.has("--bend-exact-sweep-experiment")
	weld_bend_collision_experiment=args.has("--welded-bend-capsule-experiment")
	var packed := load(scene_path) as PackedScene
	if packed == null:
		quit(2)
		return
	scene = packed.instantiate() as Node3D
	root.add_child(scene)
	await frame()
	terrain = scene.get_node_or_null("R74Terrain") as Node3D
	if terrain == null or not terrain.has_method("bend_center_at"):
		printerr("No constructed bend in requested scene")
		quit(2)
		return
	span = terrain.bend_length_m
	current_bend_body = scene.get_node_or_null("StageK316/BendPavement/Collision") as StaticBody3D
	if weld_bend_collision_experiment and not experimental_collision_weld():
		printerr("Could not construct exact reference-only weld")
		quit(2)
		return
	await frame()
	if span<22.0 or span>26.0:
		printerr("Invalid native bend span: ",span)
		quit(2)
		return
	for n in range(161):
		var s := lerpf(-8.,span+2.,float(n)/160.)
		stations.append(s)
		points.append(xz(ctr(s)))
	for direction: float in [1.,-1.]:
		for top_speed: float in [1.72,2.65]:
			for offset: float in [-.65,0.,.65]:
				var out := await trial(direction,top_speed,offset,false)
				lines.append(out)
				if not out.pass:
					issues.append("%s: %s" % [out.name,str(out.errors)])
	for offset: float in [-.55,0.,.55]:
		var out := await trial(1.0,2.65,offset,true)
		lines.append(out)
		if not out.pass:
			issues.append("%s: %s" % [out.name,str(out.errors)])
	for s: float in [8.,10.,12.]:
		var wrong := await miss_bowl_turn(s)
		lines.append(wrong)
		if not wrong.pass:
			issues.append("%s: %s" % [wrong.name,str(wrong.errors)])
	print("BEND_RIDE_QA ",JSON.stringify({"scene":scene_path,"bend_opt_in_experiment":isolated_bend_capsule_experiment,"weld_test_only":weld_bend_collision_experiment,"length_m":span,"trials":lines,"issues":issues}))
	quit(0 if issues.is_empty() else 1)

func trial(direction: float,speed: float,offset: float,missed: bool) -> Dictionary:
	var label := "%s %s %.2f offset %.2f" % ["missed stop" if missed else "paced/brake",
		"north" if direction>0 else "south",speed,offset]
	var err: Array[String]=[]
	var start_s := (-4.0 if direction>0 else span-1.7) if not missed else span-4.7
	var brake_s := span-5.5 if direction>0 else -3.85
	var spawn := position_at(start_s,offset)
	var first := ray(spawn,3,-3)
	if first.is_empty():
		return {"name":label,"pass":false,"errors":["no actual start support"]}
	var rider := Rider.new()
	root.add_child(rider)
	rider.reset_at(first.position+Vector3.UP*.302)
	rider.velocity=Vector3.ZERO
	for i in 23: await frame()
	if not rider.is_on_floor(): err.append("failed to settle onto native floor")
	rider.heading=tangent(start_s)*direction if not missed else tangent(span)
	rider.velocity=rider.heading*speed
	var wheels: Array[MeshInstance3D] = []
	var tread: Array[PackedVector3Array] = []
	for side in ["FL","FR","RL","RR"]:
		var w := rider.find_child("skateboard_wheel_"+side+"_mesh",true,false) as MeshInstance3D
		if w != null and w.mesh != null:
			wheels.append(w)
			var arr := PackedVector3Array()
			for mesh_i in w.mesh.get_surface_count():
				arr.append_array(w.mesh.surface_get_arrays(mesh_i)[Mesh.ARRAY_VERTEX])
			tread.append(arr)
	if wheels.size()!=4: err.append("expected four actual rendered wheel meshes")
	var pad_names: Dictionary = {}
	var wall_names: Dictionary = {}
	var unexpected_names: Dictionary = {}
	var brake := false
	var stopped := false
	var floor_losses := 0
	var wheel_ray_misses := 0
	var samples := 0
	var lifts := 0
	var max_tread_mm := -INF
	var max_cross := 0.0
	var peak := 0.0
	var left_deg := 0.0
	var right_deg := 0.0
	var finish_s := start_s
	var finish := spawn
	var loss_trace: Array = []
	var capsules_inside_3mm := 0
	var nearest := project(spawn)
	var prior_heading := rider.heading
	for tick in 1550:
		var before := nearest.x
		if not missed:
			brake = brake or direction*(before-brake_s)>=0.0
			var target := position_at(before+direction*(1.03+rider.velocity.length()*.26),offset)
			var toward := target-rider.global_position
			toward.y=0.0
			if toward.length_squared()>0.02:
				var angle := rider.heading.signed_angle_to(toward.normalized(),Vector3.UP)
				rider.steer=clampf(angle*2.6,-.94,.94)
			rider.throttle=-1. if brake else (.12 if rider.velocity.length()<speed-.012 else 0.)
		else:
			rider.steer=0.
			rider.throttle=.12 if rider.velocity.length()<speed-.012 else 0.
		await frame()
		finish = rider.global_position
		if not finish.is_finite():
			err.append("nonfinite live rider")
			break
		nearest=project(finish)
		finish_s=nearest.x
		max_cross=maxf(max_cross,absf(nearest.y))
		peak=maxf(peak,rider.velocity.length())
		var signed_deg := rad_to_deg(prior_heading.signed_angle_to(rider.heading,Vector3.UP))
		prior_heading=rider.heading
		left_deg+=maxf(0.0,signed_deg)
		right_deg+=maxf(0.0,-signed_deg)
		var support := ray(finish,.85,-1.5,[rider.get_rid()])
		if not support.is_empty():
			var nm := track_label(support.collider,finish_s)
			pad_names[nm]=1+int(pad_names.get(nm,0))
			if nm not in ["K316Path","BendPavement"]:
				unexpected_names[nm]=true
			# The production rider's existing real capsule sweep may be
			# bound only to a scene body which explicitly opts in.
			var do_experiment: bool = isolated_bend_capsule_experiment and support.collider == current_bend_body
			rider.rolling_contact_surface=support.collider if do_experiment or support.collider.is_in_group(ROLLING) else null
		else:
			unexpected_names["no floor ray"]=true
		if not rider.is_on_floor():
			floor_losses+=1
			var swept := native_capsule_surface(rider)
			capsules_inside_3mm += int(not swept.is_empty())
			if loss_trace.size()<40:
				loss_trace.append({"tick":tick,"s":finish_s,"side":nearest.y,"y":finish.y,
					"surface_y":support.position.y if not support.is_empty() else null,"capsule_sweep":swept})
		if tick%4==0 and wheels.size()==4:
			var lowest := INF
			var hit_count := 0
			for j in wheels.size():
				var w := wheels[j]
				var h := ray(w.global_position,.23,-.42,[rider.get_rid()])
				if h.is_empty():
					wheel_ray_misses+=1
					continue
				hit_count+=1
				var near := w.to_local(h.position)
				var plane: Vector3 = w.global_basis.transposed()*h.normal
				for v: Vector3 in tread[j]:
					lowest=minf(lowest,1000.*plane.dot(v-near))
			if hit_count==4:
				samples+=1
				max_tread_mm=maxf(max_tread_mm,lowest)
				lifts+=int(lowest>5.0)
		for j in rider.get_slide_collision_count():
			var c := rider.get_slide_collision(j)
			if c.get_normal().y<.70:
				wall_names[name_of(c.get_collider())]=true
		if ((brake and not missed) or (missed and not wall_names.is_empty())) and rider.velocity.length()<.10:
			stopped=true
			break
		if finish_s>span+.35 or finish_s<-7.4 or max_cross>2.45:
			break
	rider.queue_free()
	await frame()
	if peak>SPEED_LIMIT: err.append("pace exceeded 10 km/h")
	if floor_losses: err.append("unexpected native floor dropout")
	if wheel_ray_misses or lifts or samples<10: err.append("rendered wheel support gate failed")
	if not stopped: err.append("did not stop")
	if max_cross>WIDTH-.30: err.append("left capsule clearance envelope")
	if not unexpected_names.is_empty(): err.append("unexpected terrain under board")
	if not missed:
		if not wall_names.is_empty(): err.append("hit a guard on ordinary ride")
		if not pad_names.has("K316Path") or not pad_names.has("BendPavement"): err.append("did not actually traverse both surfaces")
		if finish_s>span-2.4 or direction*(finish_s-brake_s)<-.08: err.append("braking margin or target failed")
		if maxf(left_deg,right_deg)<36.0: err.append("did not actually turn through the curve")
	else:
		if wall_names.is_empty(): err.append("no actual barrier collision")
		for n in wall_names:
			if "Terminal" not in n and "EndStop" not in n:
				err.append("missed encounter used unexpected collider: "+n)
		if finish_s>span+.10: err.append("crossed physical hold")
	return {"name":label,"pass":err.is_empty(),"errors":err,"surface_steps":pad_names,"side_contacts":wall_names.keys(),
		"off_pavement":unexpected_names.keys(),"start_s":start_s,"end_s":finish_s,"max_lateral_m":max_cross,
		"last_position":[finish.x,finish.y,finish.z],"stop":stopped,"brake_margin_m":span-finish_s,
		"left_deg":left_deg,"right_deg":right_deg,"speed_mps":peak,"floor_losses":floor_losses,
		"loss_trace":loss_trace,"capsule_contacts_in_3mm":capsules_inside_3mm,"wheel_samples":samples,"wheel_ray_misses":wheel_ray_misses,
		"all_tires_over_5mm":lifts,"worst_nearest_tire_mm":max_tread_mm if is_finite(max_tread_mm) else null}

func miss_bowl_turn(s: float) -> Dictionary:
	var label := "missed bowl turn %.1f" % s
	var err: Array[String] = []
	var p := ctr(s)
	var hit := ray(p,2,-2)
	if hit.is_empty() or track_label(hit.collider,s)!="BendPavement":
		return {"name":label,"pass":false,"errors":["wrong-turn start not on original paved line"]}
	var rider := Rider.new()
	root.add_child(rider)
	rider.reset_at(hit.position+Vector3.UP*.302)
	rider.velocity=Vector3.ZERO
	for i in 24: await frame()
	if not rider.is_on_floor(): err.append("wrong-turn spawn did not settle")
	rider.heading=Vector3.BACK
	rider.velocity=Vector3.BACK*2.42
	var wall: String = ""
	var stopped := false
	var deepest_z := -INF
	var highest_speed := 0.0
	var losses := 0
	var missing_support := 0
	var touched_beyond := false
	for tick in 390:
		await frame()
		deepest_z=maxf(deepest_z,rider.global_position.z)
		highest_speed=maxf(highest_speed,rider.velocity.length())
		losses+=int(not rider.is_on_floor())
		missing_support+=int(ray(rider.global_position,.8,-1.2,[rider.get_rid()]).is_empty())
		for j in rider.get_slide_collision_count():
			var c := rider.get_slide_collision(j)
			if c.get_normal().y<.70 and c.get_collider().is_in_group(&"k316_bend_bowl_guard"):
				wall=name_of(c.get_collider())
		if not wall.is_empty() and rider.velocity.length()<.1:
			stopped=true
			break
		if deepest_z>165.66:
			touched_beyond=true
			break
		rider.throttle=.12 if rider.velocity.length()<2.38 else 0.0
	rider.queue_free()
	await frame()
	if touched_beyond: err.append("crossed held guard")
	if wall.is_empty(): err.append("no real registered return guard contact")
	if not stopped: err.append("did not stop on return panel")
	if losses or missing_support: err.append("native support not maintained")
	if highest_speed>SPEED_LIMIT: err.append("wrong-turn pace exceeds 10 km/h")
	return {"name":label,"pass":err.is_empty(),"errors":err,"contact":wall,
		"stop":stopped,"max_z":deepest_z,"max_speed":highest_speed,"floor_losses":losses,"no_support_rays":missing_support}


func native_capsule_surface(rider: SkateRider) -> Dictionary:
	var query := PhysicsTestMotionParameters3D.new()
	query.from = rider.global_transform
	query.motion = Vector3.DOWN * .003
	query.margin = rider.safe_margin
	var result := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(rider.get_rid(),query,result):
		return {}
	return {"body":name_of(result.get_collider()),"fraction":result.get_collision_safe_fraction(),
		"travel_mm":1000.*result.get_travel().length(),"normal_y":result.get_collision_normal().y}

func track_label(body: Node, s: float) -> String:
	if weld_bend_collision_experiment and body==current_bend_body and s>=0.0:
		return "BendPavement"
	return name_of(body)

func experimental_collision_weld() -> bool:
	var original := scene.get_node_or_null("StageK316/K316Path/Collision") as StaticBody3D
	if original==null or current_bend_body==null:
		return false
	var a := original.get_child(0) as CollisionShape3D
	var b := current_bend_body.get_child(0) as CollisionShape3D
	if a==null or b==null or not (a.shape is ConcavePolygonShape3D and b.shape is ConcavePolygonShape3D):
		return false
	var local_basis := a.global_transform.affine_inverse() * b.global_transform
	var faces: PackedVector3Array = a.shape.get_faces()
	for v: Vector3 in b.shape.get_faces():
		faces.append(local_basis*v)
	var seeded := ConcavePolygonShape3D.new()
	seeded.set_faces(faces)
	a.shape=seeded
	current_bend_body.collision_layer=0
	current_bend_body=original
	return true
