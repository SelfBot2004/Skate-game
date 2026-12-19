extends SceneTree
const Sc := "res://examples/breakwater_r74/BreakwaterR74H02VertTrialQA.tscn"
const Metadata := "res://art/bd04/skate_assets/h02_halfpipe/module.json"
const Rider := preload("res://scripts/rider.gd")
var checks:=0
var failures:Array[String]=[]

func _initialize()->void:run.call_deferred()
func ck(ok:bool,property:String)->void:
	checks+=1
	if not ok:failures.append(property)

func frame()->void:
	await physics_frame
	await process_frame

func ray(at:Vector3, layer:=1, skip:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*9.,at-Vector3.UP*3.,layer,skip))

func rider_trial(host:Node3D, dir:float,speed:float,width:float,kind:String)->Dictionary:
	var start:float=-dir*(9.33 if kind=="drop" else 3.6)
	var support:=ray(host.to_global(Vector3(start,0,width)))
	if support.is_empty() or support.collider!=host.body:
		return {"ok":false,"start":"no native board platform"}
	var rider:=Rider.new()
	root.add_child(rider)
	rider.reset_at(support.position+Vector3.UP*.31)
	for i in 21: await frame()
	# At the drop entry, maintain the actual advanced bank rather than
	# spawning on an artificial test slope. A stable centre start is used
	# for the other riding controls.
	var settled:=rider.is_on_floor()
	var axis:=host.global_basis.x.normalized()*dir
	rider.heading=axis
	rider.velocity=axis.slide(support.normal).normalized()*speed
	var airborne:=false
	var landed:=false
	var trough:=false
	var returned:=false
	var jump_sent:=false
	var landed_x:=INF
	var peak:=-INF
	var farthest:=-INF
	var native_ticks:=0
	var unwanted:=0
	var misses:=0
	for i in 305:
		var before:=host.to_local(rider.global_position)
		if kind=="ollie" and not jump_sent and before.x*dir> -2.6 and rider.is_on_floor():
			rider.jump_requested=true
			jump_sent=true
		await frame()
		var p:=host.to_local(rider.global_position)
		if not p.is_finite():break
		farthest=maxf(farthest,p.x*dir)
		if absf(p.x)>12.32 or absf(p.z)>5.7:
			unwanted+=1;break
		var ground:=ray(rider.global_position,1,[rider.get_rid()])
		var on_ride:bool=not ground.is_empty() and ground.collider==host.body
		if not on_ride: misses+=1
		if rider.is_on_floor() and on_ride:
			native_ticks+=1
			if absf(p.x)<.90:trough=true
			if airborne and jump_sent and not landed: landed=true;landed_x=p.x
		elif jump_sent:
			airborne=true
		if p.x*dir>5.15:peak=maxf(peak,p.y)
		if farthest>6.15 and p.x*dir<4.8:
			returned=true;break
		if kind=="ollie" and landed and p.x*dir>2.8:break
		if kind=="drop" and p.x*dir>8.5:break
	var ok := false
	match kind:
		"ollie":ok=jump_sent and airborne and landed and absf(landed_x)<6.10
		"drop":ok=trough and farthest>6.50 and native_ticks>=20
		_:ok=settled and trough and returned and peak>.49
	ok=ok and unwanted==0 and misses==0
	rider.free()
	return {"ok":ok,"kind":kind,"sign":dir,"mps":speed,"z":width,"initial_settled":settled,
		"same_ride_ticks":native_ticks,"trough":trough,"reversed":returned,"far_x_m":farthest,
		"peak_far_y_m":peak if is_finite(peak) else null,"landed_at_x_m":landed_x if is_finite(landed_x) else null,
		"left_swept_footprint":unwanted,"ground_ray_misses":misses}

func run()->void:
	var stage:=load(Sc).instantiate() as Node3D
	root.add_child(stage)
	for i in 12:await frame()
	var host:=stage.get_node("H02VertTrial")
	ck(host.installed,"native Pack20 installed")
	if not host.installed:
		print("H02_VERT_TRIAL "+JSON.stringify({"checks":checks,"failures":failures,
			"reason":host.rejected,"survey_columns":host.support_probes,
			"ground_variation_m":host.ground_variation_m if is_finite(host.ground_variation_m) else null}))
		quit(1)
		return
	var spec:=JSON.parse_string(FileAccess.get_file_as_string(Metadata)) as Dictionary
	ck(host.faces==spec.collider_triangles,"exact authored collision element count")
	ck(host.find_children("*","MeshInstance3D",true,false).size()==spec.visual_objects,"exact render object count")
	var profile: Array=spec.ride_profile_xz_m
	var max_profile_error:=0.
	var max_toe_error:=0.
	for i in range(1,profile.size()):
		var a:=Vector2(profile[i-1][0],profile[i-1][1])
		var b:=Vector2(profile[i][0],profile[i][1])
		for alpha:float in [.18,.52,.84]:
			var expected:=a.lerp(b,alpha)
			for z:float in [-5.52,-3.25,0.,3.25,5.52]:
				var loc:Vector3=host.to_global(Vector3(expected.x,expected.y,z))
				# Sample normal to the cross-section, not an ill-conditioned
				# vertical ray on a near-vertical lip (coordinates ~300m from zero).
				var normal:=Vector3(a.y-b.y,b.x-a.x,0.).normalized()
				var q:=PhysicsRayQueryParameters3D.create(loc+normal*.04,loc-normal*.04,1)
				var h:=root.world_3d.direct_space_state.intersect_ray(q)
				var miss:=loc.distance_to(h.position) if not h.is_empty() else 1000.
				max_profile_error=maxf(max_profile_error,miss)
				if absf(absf(expected.x)-4.50)<.35:max_toe_error=maxf(max_toe_error,miss)
				ck(not h.is_empty() and h.collider==host.body and miss<=.013,
					"authored curve %s, z%s" % [i,z])
	# Cross several millimetres on both sides of the exact flat/bank weld.
	for sign: float in [-1.,1.]:
		for delta: float in [-.025,-.010,-.004,0.,.004,.010,.025]:
			var point:=Vector3(sign*(4.50+delta), maxf(delta,0.)*.0005505809/.07991518,0.)
			var loc:Vector3=host.to_global(point)
			var h:=ray(loc)
			var miss:=absf(loc.y-h.position.y) if not h.is_empty() else 1000.
			max_toe_error=maxf(max_toe_error,miss)
			ck(not h.is_empty() and h.collider==host.body and miss<.0005,"exact flat-to-transition native weld")
	for plate:Dictionary in host.coping:
		for j in 9:
			var p:Vector3=(plate.start as Vector3).lerp(plate.end,float(j)/8.)
			var h:=ray(p,16)
			ck(not h.is_empty() and h.collider==plate.body and h.position.distance_to(p)<.001,
				"aligned separate coping witness")
	for x:float in [-14.75,0.,14.75]:
		for z:float in [-7.75,7.75]:
			var h:=ray(host.to_global(Vector3(x,0,z)))
			ck(not h.is_empty() and h.collider.name==&"MacroFormationCollision","clear lateral exterior")
	var trials: Array = []
	for dir:float in [-1.,1.]:
		for speed:float in [7.0,9.2]:
			for side:float in [-3.2,0.,3.2]:
				trials.append(await rider_trial(host,dir,speed,side,"return"))
		for side:float in [-2.3,0.,2.3]:
			trials.append(await rider_trial(host,dir,2.4,side,"drop"))
		trials.append(await rider_trial(host,dir,4.4,0.,"ollie"))
	var result={"checks":checks,"failures":failures,"survey_columns":host.support_probes,
		"ground_variation_m":host.ground_variation_m,"triangles":host.faces,"profile_error_m":max_profile_error,"curve_to_flat_error_m":max_toe_error,
		"trough_y_m":host.trough_y_m,"stock_trials":trials,
		"limits":"closed prototype only; stock test does not open deck access or approve upright coping tricks"}
	print("H02_VERT_TRIAL "+JSON.stringify(result))
	quit(0 if failures.is_empty() else 1)
