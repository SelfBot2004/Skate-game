extends SceneTree
const Sc := "res://examples/breakwater_r74/BreakwaterR74H01QuarterTrialQA.tscn"
const Metadata := "res://art/bd04/skate_assets/h01_quarter/module.json"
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

func rider_trial(host:Node3D,speed:float,width:float,ollie:bool)->Dictionary:
	var support:=ray(host.to_global(Vector3(-12,0,width)))
	if support.is_empty() or support.collider!=host.body:
		return {"ok":false,"start":"no native apron"}
	var rider:=Rider.new()
	root.add_child(rider)
	rider.reset_at(support.position+Vector3.UP*.31)
	for i in 21:await frame()
	var settled:=rider.is_on_floor()
	var axis:=host.global_basis.x.normalized()
	rider.heading=axis
	rider.velocity=axis.slide(support.normal).normalized()*speed
	var farthest:=-INF
	var peak:=-INF
	var native_ticks:=0
	var misses:=0
	var crossed:=false
	var returned:=false
	var jumped:=false
	var airborne:=false
	var landed:=false
	for i in 395:
		var before:=host.to_local(rider.global_position)
		if ollie and not jumped and before.x> -9.5 and rider.is_on_floor():
			rider.jump_requested=true
			jumped=true
		await frame()
		var p:=host.to_local(rider.global_position)
		farthest=maxf(farthest,p.x)
		peak=maxf(peak,p.y)
		var ground:=ray(rider.global_position,1,[rider.get_rid()])
		var on_ride:bool=not ground.is_empty() and ground.collider==host.body
		if not on_ride:
			misses+=1
			break
		if rider.is_on_floor() and on_ride:
			native_ticks+=1
			if p.x>-2.90:crossed=true
			if jumped and airborne:landed=true
		elif jumped:airborne=true
		if farthest>2 and p.x<-3.2:
			returned=true
			break
		if absf(p.z)>5.9 or p.x>10.45:break
	var ok:=settled and crossed and returned and misses==0 and native_ticks>15 and peak>.49
	if ollie:ok=ok and airborne and landed
	rider.free()
	return {"ok":ok,"mps":speed,"z":width,"initial_settled":settled,"ollie":ollie,
		"same_ride_ticks":native_ticks,"crossed_toe":crossed,"returned":returned,"max_x_m":farthest,
		"peak_y_m":peak,"airborne":airborne,"landed":landed,"ground_ray_misses":misses}

func run()->void:
	var stage:=load(Sc).instantiate() as Node3D
	root.add_child(stage)
	for i in 12:await frame()
	var host:=stage.get_node("H01QuarterTrial")
	ck(host.installed,"native Pack20 installed")
	if not host.installed:
		print("H01_QUARTER_TRIAL "+JSON.stringify({"checks":checks,"failures":failures,
			"reason":host.rejected,"survey_columns":host.support_probes,
			"ground_variation_m":host.ground_variation_m if is_finite(host.ground_variation_m) else null}))
		quit(1)
		return
	var spec:=JSON.parse_string(FileAccess.get_file_as_string(Metadata)) as Dictionary
	ck(host.faces==spec.collider_triangles,"exact authored collision element count")
	ck(host.get_node("Pack20OriginalVisual").find_children("*","MeshInstance3D",true,false).size()==spec.visual_objects,"exact render object count")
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
				var normal:Vector3=(host.global_basis*Vector3(a.y-b.y,b.x-a.x,0.)).normalized()
				var q:=PhysicsRayQueryParameters3D.create(loc+normal*.04,loc-normal*.04,1)
				var h:=root.world_3d.direct_space_state.intersect_ray(q)
				var miss:=loc.distance_to(h.position) if not h.is_empty() else 1000.
				max_profile_error=maxf(max_profile_error,miss)
				if absf(expected.x)<.35:max_toe_error=maxf(max_toe_error,miss)
				ck(not h.is_empty() and h.collider==host.body and miss<=.013,
					"authored curve %s, z%s" % [i,z])
	ck(host.apron_faces==40,"authored apron collision triangles")
	for z:float in [-5.8,-3.,0.,3.,5.8]:
		for delta:float in [-.025,-.010,-.004,0.,.004,.010,.025]:
			var loc:Vector3=host.to_global(Vector3(-3.+delta,0,z))
			var h:=ray(loc)
			var miss:=absf(loc.y-h.position.y) if not h.is_empty() else 1000.
			max_toe_error=maxf(max_toe_error,miss)
			ck(not h.is_empty() and h.collider==host.body and miss<.0005,"apron-to-kit weld")
	for x_step:int in 36:
		for z:float in [-5.8,-3.,0.,3.,5.8]:
			var loc:Vector3=host.to_global(Vector3(lerpf(-21.85,-3.03,float(x_step)/35.),0,z))
			var h:=ray(loc)
			ck(not h.is_empty() and h.collider==host.body and h.normal.y>.999,
				"native apron clear above the existing subgrade")
	for plate:Dictionary in host.coping:
		for j in 9:
			var p:Vector3=(plate.start as Vector3).lerp(plate.end,float(j)/8.)
			var h:=ray(p,16)
			ck(not h.is_empty() and h.collider==plate.body and h.position.distance_to(p)<.001,
				"aligned separate coping witness")
	for x:float in [-23.5,0.,11.5]:
		for z:float in [-6.75,6.75]:
			var h:=ray(host.to_global(Vector3(x,0,z)))
			ck(not h.is_empty() and h.collider.name==&"MacroFormationCollision","clear lateral exterior")
	var trials:Array=[]
	for speed:float in [7.5,9.5,11.5]:
		for side:float in [-4.,0.,4.]:
			var t:=await rider_trial(host,speed,side,false)
			trials.append(t)
			ck(t.ok,"stock roll-up and rollback %s/%s" %[speed,side])
	for side:float in [-3.,0.,3.]:
		var t:=await rider_trial(host,8.0,side,true)
		trials.append(t)
		ck(t.ok,"stock apron ollie & return %s" %side)
	var result={"checks":checks,"failures":failures,"survey_columns":host.support_probes,
		"ground_variation_m":host.ground_variation_m,"triangles":host.faces,"profile_error_m":max_profile_error,"curve_to_flat_error_m":max_toe_error,
		"trough_y_m":host.trough_y_m,"stock_trials":trials,
		"limits":"closed prototype only; no deck access, public circuit or coping approval"}
	print("H01_QUARTER_TRIAL "+JSON.stringify(result))
	quit(0 if failures.is_empty() else 1)
