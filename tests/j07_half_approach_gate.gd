extends "res://tests/breakwater_premade_asset_pass.gd"
const SCENE := "res://examples/breakwater_r74/j07_half_approach/BreakwaterJ07HalfApproachQA.tscn"
const SPAN := Vector2(358.25,374.00)

func j_ray(space: PhysicsDirectSpaceState3D,p: Vector3,exclude: Array[RID]=[]) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP*2.,1,exclude))

func run() -> void:
	var packed:=load(SCENE) as PackedScene
	var scene:=packed.instantiate() as Node3D
	var t:=scene.get_node("R74Terrain")
	t.j07_deferred_for_gate=true
	root.add_child(scene)
	for i in 12: await physics_frame
	var points:=PackedVector2Array()
	# Protected K3-20 side along N02, both nominal crossing corridors near
	# the actual bend, and inherited neighboring native approach bodies.
	for x: int in range(47,69):
		for z: float in [140.5,141.5,143.0,145.0,147.5,150.0,126.0,128.0,130.0]:
			points.append(Vector2(x+.17,z))
	for x: int in range(73,91):
		for z: float in [133.,135.,137.,139.,141.]:
			points.append(Vector2(x+.19,z))
	for x: float in [41.1,44.7,45.5,67.5,69.5,71.5,73.5]:
		for z: float in [132.,136.,137.5,139.,141.5,145.]:
			points.append(Vector2(x,z))
	var before:=geometry(scene)
	var old_floor: Array=cast_columns(scene,{"old":points}).old
	t.install_j07_grade()
	for i in 10: await physics_frame
	check(t.j07_ready,["native half-grade installed",t.j07_error])
	if not t.j07_ready:
		print("J07_HALF_APPROACH_GATE "+JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	var world:=scene.get_world_3d().direct_space_state
	var after:=geometry(scene)
	var was:=0
	for key: String in before:
		if key.begins_with("R74Terrain/MacroFormationCollision/"): continue
		check(after.get(key)==before[key],["inherited exact collision signature",key])
		was+=1
	var next_floor: Array=cast_columns(scene,{"old":points}).old
	var old_drift:=0.
	for i in points.size():
		var a: Array=old_floor[i]
		var b: Array=next_floor[i]
		check(a.size()==b.size(),["protected floor sample exists",points[i],a,b])
		if a.size()==2 and b.size()==2:
			check(a[0]==b[0] and absf(float(a[1])-float(b[1]))<.0001,["protected approach and crossing floor",points[i],a,b])
			old_drift=maxf(old_drift,absf(float(a[1])-float(b[1])))
	check(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro collision owner")
	check(t.j07_caps.size()==2,"two physically present caps")
	var excluded: Array[RID]=[]
	for cap: StaticBody3D in t.j07_caps: excluded.append(cap.get_rid())
	var samples:=0
	var exclusive:=0
	var deviation:=0.
	var steep:=0.
	for k in 63:
		var s:=SPAN.x+.125+.25*k
		for check_point: Array in [[-5.59,"Footway"],[-4.92,"Footway"],[-3.9,"Footway"],[-3.755,"KerbTop"],[-3.61,"Carriageway"],[-2.5,"Carriageway"],[-1.5,"Carriageway"],[-.42,"Carriageway"],[-.12,"Carriageway"]]:
			var u: float=check_point[0]
			var p: Vector3=t.j07_at(s,u)
			var h:=j_ray(world,p,excluded)
			check(not h.is_empty() and h.collider.get_parent().name=="J07Half"+check_point[1],["exact native grade",s,u,h.get("collider")])
			if not h.is_empty():
				var diff:=absf(float(h.position.y)-p.y)
				deviation=maxf(deviation,diff)
				steep=maxf(steep,Vector2(h.normal.x,h.normal.z).length()/float(h.normal.y)*100.)
				check(diff<.002,["surveyed native height",s,u,diff])
				if k%5==0:
					var d:=excluded.duplicate()
					d.append(h.rid)
					var ghost:=j_ray(world,p,d)
					check(ghost.is_empty(),["no overlapping hidden floor",s,u,ghost.get("collider")])
					exclusive+=int(ghost.is_empty())
			samples+=1
	var guard_hits:=0
	var guard_sweeps:=0
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.19
	capsule.height=.55
	for i in t.j07_caps.size():
		var cap: StaticBody3D=t.j07_caps[i]
		var s:=SPAN.x+.28 if i==0 else SPAN.y-.28
		var right: Vector2=t._batch_right(t.j07_row,s)
		var axis:=Vector2(right.y,-right.x)
		var tangent:=Vector3(axis.x,0.,axis.y)
		for lateral: float in [-5.88,-4.6,-3.25,-2.4,-.3]:
			var p: Vector3=t.j07_at(s,lateral)
			p.y=cap.global_position.y+.67
			for d:float in [-1.,1.]:
				var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+tangent*d*.65,p-tangent*d*.65,1))
				check(not hit.is_empty() and hit.collider==cap,["exact end cap rays",cap.name,lateral,d])
				guard_hits+=1
				var probe:=PhysicsShapeQueryParameters3D.new()
				probe.shape=capsule
				probe.collision_mask=1
				probe.transform=Transform3D(Basis.IDENTITY,p+tangent*d*.65)
				probe.motion=-tangent*d*1.3
				var fractions:=world.cast_motion(probe)
				check(fractions.size()==2 and fractions[0]<.60 and fractions[0]>.1,["solid end sweep stops",cap.name,lateral,d,fractions])
				guard_sweeps+=1
	print("J07_HALF_APPROACH_GATE "+JSON.stringify({"checks":checks,"errors":errors.slice(0,50),"error_count":errors.size(),
		"surfaced_south_half_only_m":SPAN.y-SPAN.x,"added_road_ledger_m":0,
		"road_ready":false,"paved_width_m":3.65,"footway_width_m":1.8,"formed_m2":t.j07_area,
		"native_support_samples":samples,"no_lower_duplicate_floor":exclusive,"maximum_grade_pct":steep,
		"max_grade_height_residual_mm":deviation*1000.,"unchanged_protected_columns":points.size(),
		"max_protected_moved_mm":old_drift*1000.,"retained_collider_signatures":was,
		"preserved_batch_spans":t.road_rows.size(),"end_cap_rays":guard_hits,"swept_cap_stops":guard_sweeps}))
	quit(0 if errors.is_empty() else 1)
