extends "res://tests/e01_quay_join_gate.gd"
## Separate human-envelope check on the current district playtest host.
const ACTIVE := "res://examples/breakwater_r74/e02_lower_join/EastClosedRoadLinksQA.tscn"

func run() -> void:
	var scene:Node3D=load(ACTIVE).instantiate()
	root.add_child(scene)
	for _i in 36: await physics_frame
	var t:=scene.get_node("R74Terrain")
	check(t.quay_bridge_ready and t.batch_rejected.is_empty(),["active road owner",t.batch_rejected])
	var body:=CapsuleShape3D.new()
	body.radius=.30
	body.height=1.85
	var probe:=PhysicsShapeQueryParameters3D.new()
	probe.shape=body
	probe.collision_mask=1
	probe.collide_with_areas=false
	var checked_columns:=0
	var clear_body_slices:=0
	var max_crossfall:=0.
	var max_grade:=0.
	var max_floor_error:=0.
	var recent: Array[Vector3]=[]
	for j in 351:
		var at:=98.+j*.20
		var profile: Array[Vector3]=[]
		for off:float in [3.89,4.22,4.70,5.17,5.54]:
			var p:=point(t,at,off)
			var hit:=ray(p+Vector3.UP*.065,p-Vector3.UP*.045)
			var floor_owner:=String(hit.collider.get_parent().name) if not hit.is_empty() else ""
			var delta:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			var belongs:bool=floor_owner.begins_with(ID) or floor_owner.begins_with("E01East")
			check(belongs and "Footway" in floor_owner and delta<=.008,["positive footway quality",at,off,delta,floor_owner])
			if not belongs:continue
			checked_columns+=1
			max_floor_error=maxf(max_floor_error,delta)
			var second:=ray(p+Vector3.UP*.065,p-Vector3.UP*.12,hit.rid)
			check(second.is_empty(),["second collidable substrate",at,off])
			profile.append(hit.position)
			if off<4. or off>5.3:continue
			probe.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*(body.height*.5+.025))
			var blocked:=root.world_3d.direct_space_state.intersect_shape(probe,6)
			check(blocked.is_empty(),["human clearance",at,off,blocked.size()])
			clear_body_slices+=1
		if profile.size()==5:
			var crossfall:=absf(profile[4].y-profile[0].y)/1.65
			max_crossfall=maxf(max_crossfall,crossfall)
			check(crossfall<=.025,["native crossfall",at,crossfall])
			if recent.size()==5:
				for k in 5:
					var step:=Vector2(profile[k].x-recent[k].x,profile[k].z-recent[k].z).length()
					var grade:=absf(profile[k].y-recent[k].y)/step
					max_grade=maxf(max_grade,grade)
					check(grade<=.05,["longitudinal grade",at,k,grade])
		recent=profile
	# Verify the real outer stops separately; neither sampled approach bypasses them.
	var stop_rays:=0
	for pair: Array in FAR:
		var record: Dictionary=scene.get_node(pair[0]).installed.get(pair[1],{})
		check(not record.is_empty(),["original outer stop",pair])
		if record.is_empty():continue
		var n:Vector2=record.axis
		var along:=Vector3(n.y,0.,-n.x)*.36
		for u:float in [-.42,-.20,0.,.20,.42]:
			var xy:Vector2=record.xz+n*u*float(record.width)
			var p:=Vector3(xy.x,float(record.bottom)+.62,xy.y)
			for sign_dir:float in [-1.,1.]:
				var hit:=ray(p+along*sign_dir,p-along*sign_dir)
				check(not hit.is_empty() and hit.collider==record.body,["original cap stops",pair,u,sign_dir])
				stop_rays+=1
	print("EAST_E01_WALK ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,20),
		"entry":ACTIVE,"stations_m":[98.,168.],"footway_stations_spacing_m":.20,"collision_column_samples":checked_columns,
		"body_capsule_clearance_samples":clear_body_slices,"human_capsule_m":{"radius":body.radius,"height":body.height,"lift":.025},
		"retained_cap_rays":stop_rays,"max_grade_pct":max_grade*100.,"max_crossfall_pct":max_crossfall*100.,
		"max_floor_error_mm":max_floor_error*1000.,"geometry_or_route_modified":false}))
	quit(int(not errors.is_empty()))
