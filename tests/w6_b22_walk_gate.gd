extends SceneTree
const MAP := preload("res://examples/breakwater_r74/w6_b22_walk/W6B22QuayFootwayQA.tscn")
var checks := 0
var failures: Array = []

func _initialize() -> void: run.call_deferred()

func ck(ok: bool, label: Variant) -> void:
	checks+=1
	if not ok: failures.append(label)

func v(p: Vector2,y: float) -> Vector3: return Vector3(p.x,y,p.y)

func run() -> void:
	var map := MAP.instantiate() as Node3D
	var walk := map.get_node("W6B22QuayFootway")
	map.remove_child(walk)
	root.add_child(map)
	for i in 12: await physics_frame
	var roads := map.get_node("R74Terrain")
	var holds := map.get_node("RoadBatchHolds")
	var world := map.get_world_3d().direct_space_state
	ck(holds.closed_ready and holds.installed.size()==80 and roads.batch_rejected.is_empty(),"all 80 original road holds")
	ck(map.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one original terrain owner")
	var inherited: Dictionary = {}
	for id: String in holds.installed:
		inherited[id] = holds.installed[id].footprint.duplicate()
	var retained: Array[Dictionary] = []
	var controls := [Vector2(51.,-2.),Vector2(81.75,-2.)]
	for i in 114:
		for d: float in [-1.38,1.38]: controls.append(Vector2(52.625+.25*i,-2.+d))
	for p: Vector2 in controls:
		var h: float=roads.macro_y(p)
		retained.append(world.intersect_ray(PhysicsRayQueryParameters3D.create(v(p,h+.3),v(p,h-.3),1)))
	map.add_child(walk)
	for i in 22: await physics_frame
	ck(walk.installed and walk.caps.size()==2 and absf(walk.built_length_m-28.5)<.001,"exact paved strip and new barriers")
	for id: String in inherited:
		ck(holds.installed.has(id) and holds.installed[id].footprint==inherited[id],["unchanged cap footprint",id])
	for i in controls.size():
		var p: Vector2=controls[i]
		var h: float=roads.macro_y(p)
		var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(v(p,h+.3),v(p,h-.3),1))
		ck(not hit.is_empty() and hit==retained[i],["unchanged approach/side owner and height",p])
	var guards: Array[RID]=[]
	for cap: StaticBody3D in walk.caps: guards.append(cap.get_rid())
	var deck := 0
	var guard_hits := 0
	var drift := 0.
	if walk.installed:
		for i in 228:
			var s := 52.5+(i+.37)*.125
			for u: float in [-1.1,-.92,-.52,-.08,.13,.54,.94,1.1]:
				var p: Vector2=walk.point_at(s,u)
				var h: float=walk.top_y(s,u)
				var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(v(p,h+.3),v(p,h-.2),1,guards))
				var delta:=absf(hit.position.y-h) if not hit.is_empty() else INF
				ck(not hit.is_empty() and hit.collider==walk.pavement_body and delta<.005,["solid native deck or kerb",s,u])
				if delta<INF: drift=maxf(drift,delta)
				deck+=1
		for j in walk.caps.size():
			var s: float=walk.caps[j].position.x
			for u: float in [-1.135,-.9,-.43,0.,.43,.9,1.135]:
				for d: float in [-1.,1.]:
					for lift: float in [.3,.8]:
						var h: float=walk.top_y(s,u)+lift
						var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(v(walk.point_at(s+d*.32,u),h),v(walk.point_at(s-d*.32,u),h),1))
						var ok: bool=not hit.is_empty() and hit.collider==walk.caps[j]
						ck(ok,["physical two-way hold",j,u,d,lift])
						guard_hits+=int(ok)
	print("W6_B22_WALK ",JSON.stringify({"checks":checks,"errors":failures.slice(0,25),"failure_count":failures.size(),
		"walk_m":walk.built_length_m,"clear_width_m":2.,"limits_world_x_m":[52.5,81.],"world_z_m":-2.,
		"retained_road_caps":inherited.size(),"retained_approach_and_side_rays":controls.size(),
		"deck_kerb_rays":deck,"physical_cap_hits":guard_hits,"max_profile_error_mm":drift*1000.,
		"maximum_longitudinal_grade_percent":100.*float(walk.get_meta("maximum_longitudinal_grade",0.))}))
	quit(int(not failures.is_empty()))
