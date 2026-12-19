extends Node3D
## One explicitly named QA entry inside E01. Not a teleport link, global spawn
## or alternative floor solver. No shape, road, barrier or save is modified.
const RIDER=preload("res://scripts/rider.gd")
const PORTAL_ID:="e01-quay-recovery"
const STATION_M:=166.75
const BODY:="E01EastCarriageway"
const WEST_HOLD:="E01CustomsLinkStartHold"
const EAST_HOLD:="E01Section01EndHold"
const MAX_SHORT_GAP_M:=.008
const RUNOUT_M:=2.5

func _terrain()->Node:
	return get_parent().get_node_or_null("R74Terrain")

func _surface(t:Node,s:float,u:float)->Vector3:
	var centre:Vector3=t.e01_east_center_at(s)
	var lateral:Vector2=t.e01_east_right_at(s)
	return Vector3(centre.x+lateral.x*u,t.e01_east_surface_y(s,u),centre.z+lateral.y*u)

func _floor(point:Vector3)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.025,point-Vector3.UP*.02,1)
	q.hit_back_faces=false
	return get_world_3d().direct_space_state.intersect_ray(q)

func _cap(road_hold_path:String, key:String)->Dictionary:
	var owner:=get_parent().get_node_or_null(road_hold_path)
	if owner==null or not owner.closed_ready:return {}
	var hold:Dictionary=owner.installed.get(key,{})
	if hold.is_empty() or not is_instance_valid(hold.get("body")) or not hold.body.is_inside_tree():return {}
	return hold

func resolve_portal(id:String)->Dictionary:
	var t:=_terrain()
	if id!=PORTAL_ID or t==null or not t.get("quay_bridge_ready"):return {}
	var west:=_cap("RoadBatchHolds",WEST_HOLD)
	var east:=_cap("E01EastHolds",EAST_HOLD)
	if west.is_empty() or east.is_empty():return {}
	if west.terminal!=96.5 or east.terminal!=170.25 or not STATION_M>west.station+RUNOUT_M or not STATION_M<east.station-3.:return {}
	var point:=_surface(t,STATION_M,0.)
	var forward:=_surface(t,STATION_M-.20,0.)-_surface(t,STATION_M+.20,0.)
	forward.y=0.
	if forward.length()<.30:return {}
	forward=forward.normalized()
	var max_delta:=0.
	var minslope:=1.
	var sampled:=0
	# Verify the wheel/board envelope, flanked by an actual 2.5 m downhill
	# takeoff line. The short rays must all name the same real carriageway.
	for ds:float in [-RUNOUT_M,-2.,-1.25,-.43,0.,.43]:
		for u:float in [-.24,0.,.24]:
			var exact:=_surface(t,STATION_M+ds,u)
			var hit:=_floor(exact)
			if hit.is_empty() or String(hit.collider.get_parent().name)!=BODY:return {}
			var delta:=absf(hit.position.y-exact.y)
			if delta>MAX_SHORT_GAP_M or hit.normal.y<.985:return {}
			max_delta=maxf(max_delta,delta)
			minslope=minf(minslope,hit.normal.y)
			sampled+=1
	var spawn:=point+Vector3.UP*.304
	# Identical stock collider dimensions; no alternate player controller.
	var collision:=CapsuleShape3D.new()
	collision.radius=.24
	collision.height=.60
	var test:=PhysicsShapeQueryParameters3D.new()
	test.shape=collision
	test.transform=Transform3D(Basis.IDENTITY,spawn)
	test.collision_mask=1
	var blocking:=get_world_3d().direct_space_state.intersect_shape(test,4)
	if not blocking.is_empty():return {}
	# Body-height runout is checked for guard panels or props. Floor support
	# remains checked independently above, avoiding false support via a prop.
	for side:float in [-.23,0.,.23]:
		var from:=_surface(t,STATION_M+.43,side)+Vector3.UP*.38
		var to:=_surface(t,STATION_M-RUNOUT_M,side)+Vector3.UP*.38
		var ray:=PhysicsRayQueryParameters3D.create(from,to,1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return {}
	return {"id":id,"station_m":STATION_M,"position":spawn,"heading":forward,
		"support_rays":sampled,"max_floor_delta_m":max_delta,"min_floor_normal_y":minslope,
		"far_stop_standoff_m":float(east.station)-STATION_M,"floor_owner":BODY,
		"scope":"E01 closed return entry, not an E01/E02 connection"}

func spawn_return_rider()->CharacterBody3D:
	if has_node("QuayPortalStockRider"):return null
	var site:=resolve_portal(PORTAL_ID)
	if site.is_empty():return null
	var rider:=RIDER.new()
	rider.name="QuayPortalStockRider"
	add_child(rider)
	rider.reset_at(site.position)
	rider.heading=site.heading
	rider.velocity=Vector3.ZERO
	return rider
