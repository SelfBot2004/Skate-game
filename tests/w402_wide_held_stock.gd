extends "res://tests/w402_wide_closed_host.gd"
## Replays the proved full host gate before any stock input. Every gate stays solid.
const Rider := preload("res://scripts/rider.gd")
const STOCK_SHA := "2eff883e5260c981266b8da6756f7c2a61a28a412431473b661b13d5ff737407"
var trial_rows: Array[Dictionary] = []
var host_axis := Vector2.ZERO
var host_dir := Vector2.ZERO
var active_host: Node3D
var cage_frozen: Dictionary = {}
var shape_lock := ""

func step() -> void:
	await physics_frame
	await process_frame

func su(p:Vector3) -> Vector2:
	var rel:=Vector2(p.x,p.z)-host_axis
	return Vector2(rel.dot(host_dir),rel.dot(Vector2(-host_dir.y,host_dir.x)))

func safety_snapshot() -> Dictionary:
	var r:Node=active_host.get_node("R74Terrain")
	var panel_root:Node=active_host.get_node("WestFootwayHolds")
	var out:Dictionary={}
	for id:String in r.installed_guards:
		var n:StaticBody3D=r.installed_guards[id].node
		out[id]=[n.collision_layer,n.transform,n.get_child(0).shape.size]
	for id:String in panel_root.installed:
		var n:=panel_root.get_node(id) as StaticBody3D
		out[id]=[n.collision_layer,n.transform,n.get_child(0).shape.size]
	return out

func at(p:Vector2) -> Vector3:
	return world(host_axis,host_dir,p.x,p.y,0.)

func make_rider(p:Vector2,direction:Vector3) -> SkateRider:
	var pos:=at(p)
	var h:=ground([pos.x,pos.z])
	if h.is_empty():return null
	var rider:=Rider.new()
	rider.heading=direction
	active_host.add_child(rider)
	floor_only_exclusions.append(rider.get_rid())
	rider.global_position=h.position+Vector3.UP*.302
	for i: int in 24: await step()
	return rider

func trace_at(r:SkateRider, tick:int) -> Dictionary:
	var h:=ground([r.global_position.x,r.global_position.z])
	var pins:=su(r.global_position)
	return {"tick":tick,"s":pins.x,"u":pins.y,"y":r.global_position.y,"stock_floor":r.is_on_floor(),
		"stock_wall":r.is_on_wall(),"roof":owner(h),"stock_mps":r.velocity.slide(Vector3.UP).length(),
		"roof_y":h.position.y if not h.is_empty() else null}

func stop_case(a:Vector2,b:Vector2,speed_goal:float, section:String) -> Dictionary:
	var pa:=at(a)
	var pb:=at(b)
	var heading:Vector3=(pb-pa).normalized()
	var r:=await make_rider(a,heading)
	var result: Dictionary={"scope":section,"start_su":[a.x,a.y],"target_su":[b.x,b.y],"target_mps":speed_goal,
		"peak_mps":0.0,"floor_losses":0,"wall_frames":0,"out_of_band_frames":0,"support_frames":{},
		"completed":false,"flagged":[],"ticks":0}
	if r==null:
		fail("missing stock spawn floor "+section,false)
		return result
	var settled:=r.is_on_floor()
	fail("stock settled "+section,settled and r.rolling_contact_surface==null)
	if settled:
		for tick: int in range(1,901):
			var h:=r.global_position
			h.y=0.
			var distance:float=(pb-h).dot(heading)
			var v:=r.velocity.slide(Vector3.UP).length()
			if absf(distance)<=.10 and v<=.08:
				result.completed=true
				break
			if distance<-.10:break
			var desired:=minf(speed_goal,sqrt(maxf(0.,6.2*(distance-.035))))
			r.throttle=clampf((desired-v)*1.7,-.88,.85)
			var error:float=(h-pa).dot(heading.cross(Vector3.UP))
			r.steer=clampf(-error*.65,-.12,.12)
			await step()
			var sample:=trace_at(r,tick)
			var n:String=sample.roof
			var valid_support:=n in ["MacroFormationCollision","W402WideMouth"] if section=="wide" else n=="W402LowerFootwayPavement"
			var valid_region:bool=absf(sample.s-15.75)<.40 and sample.u>=-7.10 and sample.u<=-1.95 if section=="wide" else sample.s>=11.0 and sample.s<=19.3 and absf(sample.u-.45)<.5
			result.ticks=tick
			result.peak_mps=maxf(result.peak_mps,float(sample.stock_mps))
			result.floor_losses+=int(not sample.stock_floor)
			result.wall_frames+=int(sample.stock_wall)
			result.out_of_band_frames+=int(not valid_support or not valid_region)
			result.support_frames[n]=int(result.support_frames.get(n,0))+1
			if not sample.stock_floor or sample.stock_wall or not valid_support or not valid_region:
				if result.flagged.size()<30: result.flagged.append(sample)
			if result.out_of_band_frames>3:break
	var final:=r.global_position
	final.y=0.
	result.final_distance_m=final.distance_to(pb)
	result.stockspeed_reached=result.peak_mps>=speed_goal*.80
	var witnessed_floor:bool=section!="wide" or (result.support_frames.has("MacroFormationCollision") and result.support_frames.has("W402WideMouth"))
	result.passed=result.completed and witnessed_floor and result.stockspeed_reached and result.floor_losses==0 and result.wall_frames==0 and result.out_of_band_frames==0
	fail("strict stock roll "+section+" target %.2f"%speed_goal,result.passed)
	floor_only_exclusions.erase(r.get_rid())
	r.queue_free()
	await step()
	return result

func old_ollie(direction: float) -> Dictionary:
	var s:=13.20 if direction>0. else 18.05
	var a:=Vector2(s,.35)
	var heading:=(at(Vector2(s+direction,.35))-at(a)).normalized()
	var r:=await make_rider(a,heading)
	if r==null:
		fail("unchanged old deck ollie spawn",false)
		return {"scope":"old_ollie","passed":false,"direction":direction}
	var initial:=r.is_on_floor()
	var takeoff:=false
	var landed:=false
	var air:=0
	var max_rise:=0.
	var takeoff_y:=r.global_position.y
	var wall:=0
	# Establish some rolling movement using the same input interface.
	for tick: int in 20:
		r.throttle=.60
		await step()
	r.throttle=0.
	takeoff_y=r.global_position.y
	r.jump_requested=true
	for tick: int in 90:
		await step()
		max_rise=maxf(max_rise,r.global_position.y-takeoff_y)
		wall+=int(r.is_on_wall())
		if not r.is_on_floor():
			takeoff=true
			air+=1
		elif takeoff:
			landed=true
			break
	var sample:=trace_at(r,air)
	var passed:bool=initial and landed and air>30 and max_rise>.65 and r.landings==1 and wall==0 and sample.roof=="W402LowerFootwayPavement"
	var res:Dictionary={"scope":"old_ollie","direction":direction,"passed":passed,"air_frames":air,
		"rise_m":max_rise,"landings":r.landings,"wall":wall,"landing_owner":sample.roof}
	fail("independent unchanged old deck ollie + true landing",passed)
	floor_only_exclusions.erase(r.get_rid())
	r.queue_free()
	await step()
	return res

func finish(rows:Array) -> void:
	# The inherited host performs the only full mount and all real original and cage hold tests.
	if not failures.is_empty():
		super.finish(rows)
		return
	if not is_instance_valid(root.get_node_or_null("W402WideClosedQA")):
		fail("expected inherited fully held scene",false)
		super.finish(rows)
		return
	active_host=root.get_node("W402WideClosedQA")
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_CAGE_PLAN")))
	host_axis=Vector2(plan.axis_origin[0],plan.axis_origin[1])
	host_dir=Vector2(plan.forward[0],plan.forward[1])
	shape_lock=FileAccess.get_sha256("res://scripts/rider.gd")
	fail("stock rider exact script and 60Hz",shape_lock==STOCK_SHA and Engine.physics_ticks_per_second==60)
	cage_frozen=safety_snapshot()
	fail("all six temporary guards and eight old holds active",cage_frozen.size()==14)
	for key:String in cage_frozen:fail("unchanged held layer "+key,cage_frozen[key][0]==1)
	if not failures.is_empty():
		super.finish(rows)
		return
	phase("stock")
	for speed: float in [1.10,2.20,3.30]:
		var a:=Vector2(15.75,-6.82)
		var b:=Vector2(15.75,-2.18)
		trial_rows.append(await stop_case(a,b,speed,"wide"))
		trial_rows.append(await stop_case(b,a,speed,"wide"))
	for d:float in [-1.,1.]:
		var a:=Vector2(11.50,.45)
		var b:=Vector2(18.65,.45)
		trial_rows.append(await stop_case(a if d>0. else b,b if d>0. else a,2.20,"old_roll"))
		trial_rows.append(await old_ollie(d))
	fail("all guards and old holds exact after stock",cage_frozen==safety_snapshot())
	var report:Dictionary={"scope":"ACTUAL_OPT_IN_HOST_STOCK_HELD_NO_GUARD_REMOVAL","physics_hz":Engine.physics_ticks_per_second,
		"stock_sha256":shape_lock,"checks":checks,"failures":failures,"panels":rows,"treatments":trial_rows,
		"all_original_and_new_holds_unchanged":cage_frozen==safety_snapshot()}
	var output:=OS.get_environment("W402_WIDE_STOCK_REPORT")
	if not output.is_empty():
		var f:=FileAccess.open(output,FileAccess.WRITE)
		if f!=null:f.store_string(JSON.stringify(report))
	phase("stock_audited")
	print("W402_WIDE_STOCK ",JSON.stringify(report))
	super.finish(rows)
