extends "res://tests/e02_lower_join_gate.gd"
## Dedicated pedestrian envelope and kerb verification, no edits to the active host.

func run() -> void:
	var scene: Node3D=load(E02_ENTRY).instantiate()
	root.add_child(scene)
	for _i in 36: await physics_frame
	var t:=scene.get_node("R74Terrain")
	var guards:=scene.get_node("RoadBatchHolds")
	var row:Dictionary=t._batch_by_id.get(E02_ID,{})
	check(row.get("start_m")==10. and row.get("end_m")==31. and row.get("section")=="right" and row.get("width_m")==7.3,
		["exact protected E02 west side",row.get("start_m"),row.get("end_m"),row.get("section")])
	check(t.quay_bridge_ready and t.batch_rejected.is_empty() and guards.closed_ready, "active east host and closures available")
	var person:=CapsuleShape3D.new()
	person.radius=.30
	person.height=1.85
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=person
	q.collision_mask=1
	q.collide_with_areas=false
	var supports:=0
	var envelopes:=0
	var kerb_rays:=0
	var cap_rays:=0
	var max_err:=0.
	var max_crossfall:=0.
	var max_grade:=0.
	var min_reveal:=INF
	var max_reveal:=0.
	var prior: Array[Vector3]=[]
	for k in 201:
		var at:=lerpf(10.80,30.20,k/200.)
		var profile:Array[Vector3]=[]
		for u:float in [-5.54,-5.19,-4.72,-4.22,-3.89]:
			var p:=road_point(t,E02_ID,at,u)
			var hit:=ray(p+Vector3.UP*.06,p-Vector3.UP*.04)
			var owner:=String(hit.collider.get_parent().name) if not hit.is_empty() else ""
			var delta:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(owner==E02_ID+"LeftFootway" and delta<.008,["west footway ownership",at,u,owner,delta])
			if not is_finite(delta): continue
			max_err=maxf(max_err,delta)
			var other:=ray(p+Vector3.UP*.06,p-Vector3.UP*.13,hit.rid)
			check(other.is_empty(),["double support under west footway",at,u])
			supports+=1
			profile.append(hit.position)
			if u< -5.3 or u> -4.:
				continue
			q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*(person.height*.5+.025))
			var blocked:=root.world_3d.direct_space_state.intersect_shape(q,6)
			check(blocked.is_empty(),["west footway envelope",at,u,blocked.size()])
			envelopes+=1
		if profile.size()==5:
			var f:=absf(profile[0].y-profile[4].y)/1.65
			max_crossfall=maxf(max_crossfall,f)
			check(f<=.025,["native west crossfall",at,f])
			if prior.size()==5:
				for a in 5:
					var ds:=Vector2(profile[a].x-prior[a].x,profile[a].z-prior[a].z).length()
					var grade:=absf(profile[a].y-prior[a].y)/ds
					max_grade=maxf(max_grade,grade)
					check(grade<=.05,["west side longitudinal grade",at,a,grade])
		prior=profile
		var asphalt:=road_point(t,E02_ID,at,-3.59)
		var lip:=road_point(t,E02_ID,at,-3.749)
		var ra:=ray(asphalt+Vector3.UP*.045,asphalt-Vector3.UP*.035)
		var rh:=ray(lip+Vector3.UP*.045,lip-Vector3.UP*.035)
		var both: bool=not ra.is_empty() and not rh.is_empty()
		check(both and ra.collider.get_parent().name==E02_ID+"Carriageway" and rh.collider.get_parent().name==E02_ID+"LeftKerb",
			["separate kerb and asphalt faces",at])
		kerb_rays+=2
		if both:
			var dy:float=rh.position.y-ra.position.y
			min_reveal=minf(min_reveal,dy)
			max_reveal=maxf(max_reveal,dy)
			check(dy>=.10 and dy<=.14,["physical upstand",at,dy])
	for edge:String in ["StartHold","EndHold"]:
		var cap:Dictionary=guards.installed.get(E02_ID+edge,{})
		check(not cap.is_empty(),["original E02 guard",edge])
		if cap.is_empty():continue
		var axis:Vector2=cap.axis
		var along:=Vector3(axis.y,0.,-axis.x)*.32
		var centre:Vector3=t.batch_center_at(E02_ID,cap.station)
		for lateral:float in [-5.40,-4.80,-4.20,-3.85]:
			var xy:=Vector2(centre.x,centre.z)+axis*lateral
			var at:=Vector3(xy.x,float(cap.bottom)+.62,xy.y)
			for direction:float in [-1.,1.]:
				var h:=ray(at+direction*along,at-direction*along)
				check(not h.is_empty() and h.collider==cap.body,["west guard stop",edge,lateral,direction])
				cap_rays+=1
	print("EAST_E02_WALK ",JSON.stringify({"entry":E02_ENTRY,"checks":checks,"failure_count":errors.size(),
		"failures":errors.slice(0,26),"road_span_m":[10.,31.],"tested_footway_s_m":[10.8,30.2],
		"opposed_cap_rays":cap_rays,"native_footway_supports":supports,"standing_clearance_capsules":envelopes,
		"kerb_ray_count":kerb_rays,"kerb_reveal_mm":[min_reveal*1000.,max_reveal*1000.],
		"max_floor_delta_mm":max_err*1000.,"max_crossfall_pct":max_crossfall*100.,"longitudinal_grade_max_pct":max_grade*100.,
		"route_geometry_modified":false}))
	quit(int(not errors.is_empty()))
