extends RefCounted
## Phase-two diagnostic, called only by a verified held W402 test harness.
## Neither original W402 stop nor any other outer cage panel is changed.
const Rider := preload("res://scripts/rider.gd")
const TRACE_SCOPE := "HELD_TEST_ONLY_STOCK_INPUT"

var host: SceneTree
var check_count := 0
var rejected: Array = []
var trials: Array = []

func ck(ok: bool, description: Variant) -> bool:
	check_count+=1
	if not ok: rejected.append(description)
	return ok

func support_at(su:Vector2)->Dictionary:
	return host.floor_at(su.x,su.y)

func to_su(xz:Vector2) -> Vector2:
	var rel:Vector2=xz-host.axis_a
	return Vector2(rel.dot(host.forward_xz),rel.dot(host.lateral_xz))

func allowed_position(p:Vector2) -> bool:
	var stem:=p.x>=8.06 and p.x<=13.55 and p.y>=-7.28 and p.y<=-4.72
	var mouth:=p.x>=10.98 and p.x<=13.52 and p.y>=-4.72 and p.y<=-1.24
	var old_deck:=p.x>=10.98 and p.x<=16.10 and p.y>=-1.24 and p.y<=1.20
	return stem or mouth or old_deck

func support_allowed(su:Vector2, hit:Dictionary)->bool:
	if hit.is_empty(): return false
	if not allowed_position(su): return false
	if su.y < -4.50: return String(hit.collider.name)=="MacroFormationCollision"
	if su.y < -1.25: return String(hit.collider.get_parent().name)=="W402LowerFootwayEastMouth"
	return String(hit.collider.get_parent().name)=="W402LowerFootwayPavement"

func outer_checks(phase:String)->void:
	# The caller already replayed every full-cage test; repeat one
	# floor-relative bidirectional sweep on every retained fixture here.
	var paths: Array=[
		["StemStop",Vector2(7.39,-6.0),Vector2(8.56,-6.0)],
		["OuterFence",Vector2(9.8,-8.0),Vector2(9.8,-6.80)],
		["InnerFence",Vector2(9.25,-5.22),Vector2(9.25,-3.95)],
		["NearReturn",Vector2(10.19,-3.1),Vector2(11.38,-3.1)],
		["FarReturn",Vector2(13.00,-5.7),Vector2(14.22,-5.7)],
	]
	for panel:Array in paths:
		var body:StaticBody3D=host.bodies[panel[0]]
		ck(body.collision_layer==1,[phase,"outside panel layer",panel[0]])
		for reverse:bool in [false,true]:
			var s0:Vector2=panel[2] if reverse else panel[1]
			var s1:Vector2=panel[1] if reverse else panel[2]
			var a:Vector3=host.relative_probe(s0.x,s0.y,.82)
			var b:Vector3=host.relative_probe(s1.x,s1.y,.82)
			if not ck(a.is_finite() and b.is_finite(),[phase,"sweep floor",panel[0]]): continue
			var hit:Dictionary=host.sweep(a,b)
			ck(hit.clear_start and hit.travel.size()==2 and 0.<hit.travel[0] and hit.travel[1]<1.
				and String(body.name) in hit.contact,[phase,"outside_recheck",panel[0],reverse,hit])
	var olds:Node=host.scene.get_node("WestFootwayHolds")
	for cap:String in ["W402LowerFootwayStartHold","W402LowerFootwayEndHold"]:
		var d:Dictionary=olds.installed.get(cap,{})
		if not ck(not d.is_empty() and d.body.collision_layer==1,[phase,"old panel installed",cap]): continue
		var tangent:=Vector2(d.axis.y,-d.axis.x)
		for direction:float in [-1.,1.]:
			var a_xz:Vector2=d.xz+tangent*.80*direction
			var b_xz:Vector2=d.xz-tangent*.58*direction
			var s0:=to_su(a_xz)
			var s1:=to_su(b_xz)
			var a:Vector3=host.relative_probe(s0.x,s0.y,.82)
			var b:Vector3=host.relative_probe(s1.x,s1.y,.82)
			if not ck(a.is_finite() and b.is_finite(),[phase,"original sweep floor",cap]):continue
			var hit:Dictionary=host.sweep(a,b)
			ck(hit.clear_start and hit.travel.size()==2 and 0.<hit.travel[0] and hit.travel[1]<1.
				and cap in hit.contact,[phase,"original panel",cap,direction,hit])

func go(route:Array[Vector2],speed_goal:float,reverse:bool)->Dictionary:
	var headings:PackedVector3Array=[]
	for su:Vector2 in route: headings.append(host.world(su.x,su.y,0.))
	var first:=support_at(route[0])
	if not ck(support_allowed(route[0],first),["spawn support",route[0]]):return {"spawn":false}
	var r:=Rider.new()
	r.heading=(headings[1]-headings[0]).normalized()
	host.scene.add_child(r)
	r.global_position=first.position+Vector3.UP*.302
	for i in 24:await host.physics_frame
	if not ck(r.is_on_floor(),["settled rider",route[0]]):
		r.queue_free()
		await host.physics_frame
		return {"spawn":false}
	var target:=1
	var max_speed:=0.
	var floor_loss:=0
	var off_path:=0
	var wall:=0
	var advance:=0
	var ticks:=0
	var ended:=false
	var errors: Array=[]
	for i in 1200:
		var here:=r.global_position
		here.y=0.
		var movement:=headings[target]-here
		if target==headings.size()-1 and movement.length()<.19:
			ended=true
			break
		if target<headings.size()-1 and movement.length()<.24:
			target+=1
			movement=headings[target]-here
		var speed:=r.velocity.slide(Vector3.UP).length()
		var turn:=r.heading.signed_angle_to(movement.normalized(),Vector3.UP)
		r.steer=clampf(turn*2.4,-1.,1.)
		r.throttle=clampf((speed_goal-speed)*1.45,-.60,.8)
		max_speed=maxf(max_speed,speed)
		await host.physics_frame
		ticks+=1
		var su:=to_su(Vector2(r.global_position.x,r.global_position.z))
		var got:=support_at(su)
		floor_loss+=int(not r.is_on_floor())
		off_path+=int(not support_allowed(su,got))
		wall+=int(r.is_on_wall())
		advance=maxi(advance,target)
		if (not r.is_on_floor() or not support_allowed(su,got) or r.is_on_wall()) and errors.size()<20:
			errors.append([ticks,su,r.is_on_floor(),r.is_on_wall(),String(got.collider.name) if not got.is_empty() else ""])
		# Stop testing rather than letting a bad controller escape the held boundary.
		if off_path>3:break
	var final:=r.global_position
	final.y=0.
	var distance:=final.distance_to(headings[-1])
	r.queue_free()
	await host.physics_frame
	ck(ended and floor_loss==0 and off_path==0 and wall==0,["strict stock traversal",reverse,speed_goal,distance,floor_loss,off_path,wall])
	return {"reverse":reverse,"target_mps":speed_goal,"peak_mps":max_speed,"ticks":ticks,
		"floor_loss":floor_loss,"off_path":off_path,"wall":wall,"waypoint":advance,
		"final_distance_m":distance,"ended":ended,"first_flags":errors}

func run_verified(held:SceneTree, full_and_gis_verified:bool)->bool:
	host=held
	# Keep this inactive unless the enclosing held test has validated its
	# required exact native data and actual emitted GIS ownership.
	if not ck(full_and_gis_verified and host.failures.is_empty(),"requires independent full closed gate and exact native GIS"):
		return false
	var gate:StaticBody3D=host.bodies.get("MouthStop")
	if not ck(is_instance_valid(gate) and gate.collision_layer==1,"temporary mouth initially closed"):
		return false
	var route:Array[Vector2]=[Vector2(8.55,-6.00),Vector2(11.15,-6.00),
		Vector2(11.65,-5.81),Vector2(12.00,-5.45),Vector2(12.22,-4.98),
		Vector2(12.25,-3.40),Vector2(12.25,-.50),Vector2(12.57,-.12),Vector2(13.04,0.)]
	outer_checks("before")
	if not rejected.is_empty():return false
	gate.collision_layer=0
	await host.physics_frame
	outer_checks("temporary-mouth-only")
	if rejected.is_empty():
		trials.append(await go(route,.65,false))
		route.reverse()
		trials.append(await go(route,.65,true))
	gate.collision_layer=1
	await host.physics_frame
	ck(gate.collision_layer==1,"temporary mouth restored even after failed rider case")
	outer_checks("restored")
	var a:Vector3=host.relative_probe(12.25,-2.12,.82)
	var b:Vector3=host.relative_probe(12.25,-.94,.82)
	if a.is_finite() and b.is_finite():
		for rev:bool in [false,true]:
			var hit:Dictionary=host.sweep(b if rev else a,a if rev else b)
			ck(hit.clear_start and hit.travel.size()==2 and 0.<hit.travel[0] and hit.travel[1]<1.
				and "MouthStop" in hit.contact,["physical mouth restored",rev,hit])
	else: ck(false,"missing final guarded mouth support")
	print("W402_EAST_GUARDED_STOCK ",JSON.stringify({"scope":TRACE_SCOPE,"checks":check_count,
		"temporary_mouth_restored":gate.collision_layer==1,"errors":rejected,"trials":trials}, "",true,true))
	return rejected.is_empty()
