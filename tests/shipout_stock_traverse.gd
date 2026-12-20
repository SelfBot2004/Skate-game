extends "res://tests/shipout_miter_gate.gd"

var swept_stops := 0
var traverses: Array = []
var panel_restored := false
var base_ready := false
var rider_results: Array = []

func phase(tag: String) -> void:
	print("SHIPOUT_PHASE %s %d" % [tag, Time.get_ticks_msec()])

func report(full: bool) -> void:
	phase("seam_gate_report")
	if not full or not errors.is_empty() or base_ready:
		finish()
		return
	base_ready = true
	traverse.call_deferred()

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
		if not errors.is_empty():
			break
		if stop_phase==0:
			for cap in inner: cap.collision_layer=0
			await physics_frame
	if errors.is_empty():
		for reverse in [false,true]:
			phase("stock_trial_reverse_%s" % str(reverse))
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
				rider.throttle=clampf((1.15-speed)*1.6,-.6,.8)
				await physics_frame
				floor_loss+=int(not rider.is_on_floor())
				var q:=vertical(rider.global_position-Vector3.UP*.30,omitted)
				off_deck+=int(q.is_empty() or q.collider not in [m.old[0].pavement_body,m.old[1].pavement_body,m.infill])
			var finish_distance:float=(pts[-1]-rider.global_position).slide(Vector3.UP).length()
			ck(finish_distance<.2 and floor_loss==0 and off_deck==0,["stock rider strict traversal",reverse])
			rider_results.append({"reverse":reverse,"ticks":ran,"floor_loss_ticks":floor_loss,"off_deck_ticks":off_deck,"finish_distance_m":finish_distance,"waypoint":target,"waypoint_count":pts.size()})
			rider.queue_free()
			await physics_frame
	for cap in inner: cap.collision_layer=1
	await physics_frame
	panel_restored=inner[0].collision_layer==1 and inner[1].collision_layer==1
	finish()

func finish() -> void:
	print("SHIPOUT_STOCK "+JSON.stringify({"checks":checks,"errors":errors,"outer_swept_stops":swept_stops,"retained_road_caps":retained_road_caps,"traverses":rider_results,"restored_inner_panels":panel_restored,"scope":"stock SkateRider steered by input only; test-only panels"}))
	quit(int(not errors.is_empty()))
