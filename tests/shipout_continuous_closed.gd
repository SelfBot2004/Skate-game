extends "res://tests/shipout_miter_gate.gd"

var swept_stops := 0
var traverses: Array = []
var panel_restored := false
var base_ready := false
var alternate_stops := 0
var alternate_removed := false
var inside_panels_disabled := false
var rider_results: Array = []

func phase(tag: String) -> void:
	print("SHIPOUT_PHASE %s %d" % [tag, Time.get_ticks_msec()])

func report(full: bool) -> void:
	phase("seam_gate_report")
	if not full and not OS.get_cmdline_user_args().has("--pilot-kernel"):
		ck(false,"continuous stock/guard test requires --full-host")
	if not errors.is_empty() or base_ready:
		finish()
		return
	base_ready = true
	traverse.call_deferred()

func trial_speed_targets() -> Array[float]:
	return [0.85, 1.70]

func result_marker() -> String:
	return "SHIPOUT_CONTINUOUS_CLOSED"

func traverse() -> void:
	var m: Node3D = root.get_child(root.get_child_count()-1).get_node("ShipOutMiter")
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .22
	capsule.height = 1.5
	collision.shape = capsule
	body.add_child(collision)
	m.add_child(body)
	var inner: Array[StaticBody3D] = [m.old[0].caps[1],m.old[1].caps[0]]
	var outer: Array[StaticBody3D] = [m.old[0].caps[0],m.old[1].caps[1]]
	var omitted: Array[RID] = [inner[0].get_rid(),inner[1].get_rid(),outer[0].get_rid(),outer[1].get_rid()]
	var alternate: Array[StaticBody3D] = []
	var stop_stations: Array[float] = [m.old[0].limits().y - 3., m.old[1].limits().x + 3.]
	for i in range(2):
		var walk: Node3D = m.old[i]
		var s: float = stop_stations[i]
		if not (s > walk.limits().x + 1.6 and s < walk.limits().y - 1.6):
			ck(false,["alternate hold must be inside original deck and leave a sweep buffer",i,s])
			finish()
			return
		var p: Vector2 = walk.point_at(s,0.)
		var tangent: Vector2 = walk.point_at(s+.2,0.) - walk.point_at(s-.2,0.)
		var stop := StaticBody3D.new()
		stop.name="ShipOutContinuousOuterHold%d" % i
		stop.collision_layer=1
		stop.collision_mask=0
		m.add_child(stop)
		stop.global_position=world_point(p,walk.top_y(s,0.)+.52)
		stop.rotation.y=atan2(tangent.x,tangent.y)
		var stop_box := BoxShape3D.new()
		stop_box.size=Vector3(2.82,1.14,.12)
		var stop_shape := CollisionShape3D.new()
		stop_shape.shape=stop_box
		stop.add_child(stop_shape)
		alternate.append(stop)
		omitted.append(stop.get_rid())
	await physics_frame
	phase("before_outer_sweeps")
	for stop_phase in range(2):
		for i in range(2):
			var walk: Node3D = m.old[i]
			var s: float = walk.limits().x+.22 if i == 0 else walk.limits().y-.22
			var toward := -1. if i == 0 else 1.
			for u:float in [-.90,0.,.90]:
				var from := world_point(walk.point_at(s-toward*.82,u), walk.top_y(s,u)+.83)
				var target := world_point(walk.point_at(s+toward*.40,u), from.y)
				body.global_position = from
				var hit := body.move_and_collide(target-from,true,.001,true)
				var ok := hit != null and hit.get_collider()==outer[i]
				ck(ok,["outer swept capsule reaches original panel",stop_phase,i,u])
				swept_stops+=int(ok)
			for u:float in [-1.18,-.60,0.,.60,1.18]:
				var alt_s: float = stop_stations[i]
				var from := world_point(walk.point_at(alt_s-toward*.62,u),walk.top_y(alt_s,u)+.83)
				var target := world_point(walk.point_at(alt_s+toward*.40,u),from.y)
				body.global_position=from
				var hit := body.move_and_collide(target-from,true,.001,true)
				var ok := hit != null and hit.get_collider()==alternate[i]
				ck(ok,["alternate swept capsule reaches new outside panel",stop_phase,i,u])
				alternate_stops+=int(ok)
		if not errors.is_empty():
			break
		if stop_phase==0:
			for cap in inner: cap.collision_layer=0
			inside_panels_disabled=true
			await physics_frame
	if errors.is_empty():
		for target_speed in trial_speed_targets():
			for reverse in [false,true]:
				phase("stock_trial_%s_reverse_%s" % [str(target_speed),str(reverse)])
				var pts: PackedVector3Array = []
				var a: Node3D = m.old[0]
				var b: Node3D = m.old[1]
				var near: float = a.limits().y - 1.2
				var far: float = b.limits().x + 1.2
				pts.append(world_point(a.point_at(near,0.),a.top_y(near,0.)))
				for row in m.stations: pts.append(row[4])
				pts.append(world_point(b.point_at(far,0.),b.top_y(far,0.)))
				if reverse: pts.reverse()
				var rider := SkateRider.new()
				rider.heading=(pts[1]-pts[0]).slide(Vector3.UP).normalized()
				m.add_child(rider)
				rider.global_position=pts[0]+Vector3.UP*.325
				for i in range(15): await physics_frame
				var target:=1
				var floor_loss:=0
				var off_deck:=0
				var ran:=0
				var peak_speed:=0.
				for tick in range(600):
					ran=tick+1
					var delta:= (pts[target]-rider.global_position).slide(Vector3.UP)
					if delta.length()<.35 and target<pts.size()-1:
						target+=1
						delta=(pts[target]-rider.global_position).slide(Vector3.UP)
					if target==pts.size()-1 and delta.length()<.20: break
					var angle:=rider.heading.signed_angle_to(delta.normalized(),Vector3.UP)
					rider.steer=clampf(angle*2.,-1.,1.)
					var speed:=rider.velocity.slide(Vector3.UP).length()
					peak_speed=maxf(peak_speed,speed)
					rider.throttle=clampf((target_speed-speed)*1.6,-.6,.8)
					await physics_frame
					floor_loss+=int(not rider.is_on_floor())
					var q:=vertical(rider.global_position-Vector3.UP*.30,omitted)
					off_deck+=int(q.is_empty() or q.collider not in [m.old[0].pavement_body,m.old[1].pavement_body,m.infill])
				var finish_distance:float=(pts[-1]-rider.global_position).slide(Vector3.UP).length()
				ck(finish_distance<.2 and floor_loss==0 and off_deck==0,["stock rider strict traversal",target_speed,reverse])
				rider_results.append({"target_speed_mps":target_speed,"peak_speed_mps":peak_speed,"reverse":reverse,"ticks":ran,"floor_loss_ticks":floor_loss,"off_deck_ticks":off_deck,"finish_distance_m":finish_distance,"waypoint":target,"waypoint_count":pts.size()})
				rider.queue_free()
				await physics_frame
	for cap in inner: cap.collision_layer=1
	await physics_frame
	panel_restored=inner[0].collision_layer==1 and inner[1].collision_layer==1
	ck(panel_restored,"both original inner panels restored")
	if panel_restored:
		for stop in alternate: stop.queue_free()
		await process_frame
		alternate_removed=not is_instance_valid(alternate[0]) and not is_instance_valid(alternate[1])
	ck(alternate_removed,"both temporary alternate guards removed after restoration")
	finish()

func finish() -> void:
	print(result_marker()+" "+JSON.stringify({"full_host":OS.get_cmdline_user_args().has("--full-host"),"checks":checks,"errors":errors,"alternate_swept_stops":alternate_stops,"outer_swept_stops":swept_stops,"retained_road_caps":retained_road_caps,"traverses":rider_results,"restored_inner_panels":panel_restored,"alternate_removed":alternate_removed,"inside_panels_disabled":inside_panels_disabled,"scope":"stock SkateRider steered by input only; temporary alternate outside holds; original outside holds always retained"}))
	quit(int(not errors.is_empty()))
