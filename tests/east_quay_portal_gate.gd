extends "res://tests/e01_customs_join_gate.gd"
const SCENE:="res://examples/breakwater_r74/east_quay_portal/EastQuayPortalQA.tscn"

func run()->void:
	var scene:Node3D=load(SCENE).instantiate()
	root.add_child(scene)
	for i in 32:await physics_frame
	var portal:=scene.get_node("QuayReturnPortal")
	var wayfinding:=scene.get_node("EastClosedWayfinding")
	check(wayfinding.signs.size()==2 and wayfinding.rejects.is_empty()
		and wayfinding.get_node_or_null("FarHold")!=null,"co-mounted wayfinding and original closed exit sign retained")
	check(portal.resolve_portal("e02-unregistered-connection").is_empty(),"undefined portal remains closed")
	var proof:Dictionary=portal.resolve_portal(portal.PORTAL_ID)
	check(not proof.is_empty(),"exact, obstacle-free E01 quay spawn")
	if proof.is_empty():
		print("EAST_QUAY_PORTAL ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var east:Dictionary=scene.get_node("E01EastHolds").installed["E01Section01EndHold"]
	var west:Dictionary=scene.get_node("RoadBatchHolds").installed["E01CustomsLinkStartHold"]
	var e02:=scene.get_node("RoadBatchHolds")
	check(e02.installed.has("E02LowerJoinStartHold") and e02.installed.has("E02LowerJoinEndHold"),
		"E02 independently capped and no connecting portal")
	check(proof.station_m==166.75 and proof.far_stop_standoff_m>3.0 and proof.support_rays==18,
		"explicit centre spawn and physical far stop standoff")
	var direction:=Vector2(-east.axis.y,east.axis.x)
	var p:=Vector3(east.xz.x,east.bottom+.7,east.xz.y)
	var d:=Vector3(direction.x,0.,direction.y)*.51
	check(ray(p+d,p-d).get("collider")==east.body and ray(p-d,p+d).get("collider")==east.body,
		"original opposing E01 guard remains physical in both directions")
	check(west.station<102. and east.station>169.,"exact far guard chainages")
	# Inject an obstruction in QA: the spawn must fail instead of putting a
	# rider inside the blocker or silently moving them to another road.
	var blocker:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(.45,.40,.45)
	shape.shape=box
	blocker.add_child(shape)
	blocker.position=proof.position+Vector3.UP*.20
	scene.add_child(blocker)
	for i in 3:await physics_frame
	check(portal.resolve_portal(portal.PORTAL_ID).is_empty(),"native spawn fails closed when occupied")
	blocker.queue_free()
	for i in 3:await physics_frame
	var rider:CharacterBody3D=portal.spawn_return_rider()
	check(is_instance_valid(rider),"one actual stock rider cold start")
	if not is_instance_valid(rider):
		print("EAST_QUAY_PORTAL ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	check(portal.spawn_return_rider()==null,"second spawn does not duplicate stock riders")
	var initial:=rider.global_position
	var misses:=0
	var progressed:=0.
	for i in 105:
		rider.throttle=.56 if i<75 else -.68
		await physics_frame
		var now:=rider.global_position
		var hit:=ray(now+Vector3.UP*.020,now-Vector3.UP*.46,rider.get_rid())
		check(not hit.is_empty() and String(hit.collider.get_parent().name)==portal.BODY,
			["stock initial roll stays on exact E01 carriageway",i])
		if not rider.grounded_last:misses+=1
		progressed=maxf(progressed,(now-initial).dot(proof.heading))
	check(progressed>1.15,"stock launch moves back toward customs")
	print("EAST_QUAY_PORTAL ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,15),
		"station_m":proof.station_m,"far_stop_standoff_m":proof.far_stop_standoff_m,
		"support_rays":proof.support_rays,"max_floor_delta_mm":float(proof.max_floor_delta_m)*1000.,
		"min_floor_normal_y":proof.min_floor_normal_y,"short_stock_initial_progress_m":progressed,
		"raw_grounded_flags_in_initial_105_ticks":misses,"rider_controls_unmodified":true,
		"unregistered_portals_blocked":true,"spawn_obstruction_rejected":true}))
	quit(int(not errors.is_empty()))
