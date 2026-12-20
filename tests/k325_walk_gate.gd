extends SceneTree
const MAP := preload("res://examples/breakwater_r74/k325_walk/K325WalkQA.tscn")
var checks := 0
var failures: Array = []

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, label: Variant) -> void:
	checks+=1
	if not ok: failures.append(label)
func v(p: Vector2,y: float) -> Vector3: return Vector3(p.x,y,p.y)
func ray(world: PhysicsDirectSpaceState3D, p: Vector2,h:float,guards:Array[RID]=[]) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(v(p,h+.3),v(p,h-.3),1,guards))

func run() -> void:
	print("K325_WALK_PHASE load")
	var map := MAP.instantiate() as Node3D
	var walks := [map.get_node("K325Walk")]
	for walk: Node3D in walks:
		walk.owner=null
		map.remove_child(walk)
	print("K325_WALK_PHASE mount")
	root.add_child(map)
	for i in 12: await physics_frame
	print("K325_WALK_PHASE ready")
	var terrain := map.get_node("R74Terrain")
	var holds := map.get_node("RoadBatchHolds")
	var world := map.get_world_3d().direct_space_state
	ck(holds.closed_ready and holds.installed.size()==80 and terrain.batch_rejected.is_empty(),"all 80 original holds")
	ck(map.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one original macro owner")
	var inherited: Dictionary = {}
	for id: String in holds.installed:
		inherited[id]=holds.installed[id].footprint.duplicate()
	# Reserved leg between the two independently capped pieces remains the original ground.
	var controls: Array[Vector2] = [walks[0].axis(11.672617529928752),walks[0].axis(22.17261752992875)]
	for walk: Node3D in walks:
		var bounds: Vector2=walk.limits()
		var n:=roundi((bounds.y-bounds.x)/.25)
		for i in n:
			for d: float in [-2.18,2.18]:
				controls.append(walk.point_at(bounds.x+.125+.25*i,d))
	var baseline: Array[Dictionary] = []
	for p: Vector2 in controls:
		baseline.append(ray(world,p,terrain.macro_y(p)))
	var road_controls: Array[Vector3] = []
	var road_base: Array[Dictionary] = []
	for row: Dictionary in terrain.road_rows:
		for t: float in [.25,.5,.75]:
			var station: float=lerpf(row.start_m,row.end_m,t)
			var point: Vector3=terrain.batch_center_at(row.id,station)
			road_controls.append(point)
			var hit:=ray(world,Vector2(point.x,point.z),point.y)
			ck(not hit.is_empty() and hit.collider is StaticBody3D,["legacy carriageway floor",row.id,station])
			road_base.append(hit)
	ck(road_controls.size()==120,"120 old roadway samples")
	var prior:Node3D=map.get_node("K324Walk")
	ck(prior.installed and prior.caps.size()==2,"existing K3-24 kept separate and closed")
	var old_rids:Array[RID]=[]
	for c:StaticBody3D in prior.caps:
		old_rids.append(c.get_rid())
	var d:Vector2=prior.limits()
	var old_deck:Array[Dictionary]=[]
	var old_deck_inputs:Array[PhysicsRayQueryParameters3D]=[]
	for i in 24:
		var s:=lerpf(d.x,d.y,(i+.5)/24.)
		for u:float in [-1.55,0.,1.55]:
			var p:Vector2=prior.point_at(s,u)
			var h:float=prior.top_y(s,u)
			var q:=PhysicsRayQueryParameters3D.create(v(p,h+.3),v(p,h-.3),1,old_rids)
			var hit:=world.intersect_ray(q)
			ck(not hit.is_empty() and hit.collider==prior.pavement_body,"existing K3-24 deck")
			old_deck.append(hit)
			old_deck_inputs.append(q)
	var old_hits:Array[Dictionary]=[]
	var old_queries:Array[PhysicsRayQueryParameters3D]=[]
	for j in prior.caps.size():
		var s:float=d.x+.22 if j==0 else d.y-.22
		for u:float in [-1.55,-.5,0.,.5,1.55]:
			var h:float=prior.top_y(s,u)+.6
			for sign:float in [-1.,1.]:
				var q:=PhysicsRayQueryParameters3D.create(v(prior.point_at(s+sign*.32,u),h),v(prior.point_at(s-sign*.32,u),h),1)
				var hit:=world.intersect_ray(q)
				ck(not hit.is_empty() and hit.collider==prior.caps[j],"existing native K3-24 stop")
				old_hits.append(hit)
				old_queries.append(q)
	for walk: Node3D in walks: map.add_child(walk)
	for i in 22: await physics_frame
	ck(holds.closed_ready and holds.installed.size()==80,"original holds remain closed")
	for id: String in inherited:
		ck(holds.installed.has(id) and holds.installed[id].footprint==inherited[id],["same prior cap footprint",id])
	for i in controls.size():
		var p: Vector2=controls[i]
		var hit:=ray(world,p,terrain.macro_y(p))
		ck(not hit.is_empty() and hit==baseline[i],["same approach or outside-kerb hit",p])
	for i in road_controls.size():
		var point:=road_controls[i]
		var hit:=ray(world,Vector2(point.x,point.z),point.y)
		ck(not hit.is_empty() and hit==road_base[i],["retained carriageway hit",i])
	for i in old_deck.size():
		# Replay the same frozen ray. Repacking scalar start Y through a
		# Vector3 before adding 0.3 shifts the ray endpoints by an ULP.
		ck(not old_deck[i].is_empty() and world.intersect_ray(old_deck_inputs[i])==old_deck[i],["exact inherited K3-24 floor",i])
	for i in old_hits.size():
		ck(not old_hits[i].is_empty() and world.intersect_ray(old_queries[i])==old_hits[i],"exact inherited K3-24 barrier")
	var totals:=0.
	var spans:Array[Dictionary]=[]
	for i in walks.size():
		var row:=check_span(walks[i],world,8.0)
		spans.append(row)
		totals+=float(row["walk_m"])
	ck(absf(totals-8.0)<.001,"exact total measured pavement length")
	print("K325_WALK ",JSON.stringify({"checks":checks,"errors":failures.slice(0,25),"failure_count":failures.size(),
		"walk_m":totals,"clear_width_m":3.5,"retained_road_caps":inherited.size(),
		"retained_k324_deck_rays":old_deck.size(),"retained_k324_cap_rays":old_hits.size(),"retained_approach_and_side_rays":controls.size(),"retained_native_roadway_rays":road_controls.size(),"spans":spans}))
	quit(int(not failures.is_empty()))

func check_span(walk:Node3D,world:PhysicsDirectSpaceState3D,expected:float) -> Dictionary:
	ck(walk.installed and walk.caps.size()==2 and absf(walk.built_length_m-expected)<.001,"exact native span and two end caps")
	var d: Vector2=walk.limits()
	var deck := 0
	var guard_hits := 0
	var drift := 0.
	if walk.installed:
		var guards: Array[RID]=[]
		for cap: StaticBody3D in walk.caps: guards.append(cap.get_rid())
		for i in roundi((d.y-d.x)/.125):
			var s := d.x+(i+.37)*.125
			for u: float in [-1.85,-1.72,-.85,-.08,.13,.85,1.72,1.85]:
				var p: Vector2=walk.point_at(s,u)
				var h: float=walk.top_y(s,u)
				var hit:=ray(world,p,h,guards)
				var delta:=absf(hit.position.y-h) if not hit.is_empty() else INF
				ck(not hit.is_empty() and hit.collider==walk.pavement_body and delta<.005,["native deck or kerb",s,u])
				if delta<INF: drift=maxf(drift,delta)
				deck+=1
		for j in walk.caps.size():
			var s: float=d.x+.22 if j==0 else d.y-.22
			for u: float in [-1.885,-1.65,-.8,0.,.8,1.65,1.885]:
				for sign: float in [-1.,1.]:
					for lift: float in [.3,.8]:
						var h: float=walk.top_y(s,u)+lift
						var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(v(walk.point_at(s+sign*.32,u),h),v(walk.point_at(s-sign*.32,u),h),1))
						var ok: bool=not hit.is_empty() and hit.collider==walk.caps[j]
						ck(ok,["physical two-way hold",j,u,sign,lift])
						guard_hits+=int(ok)
	var a: Vector2=walk.axis(d.x)
	var b: Vector2=walk.axis(d.y)
	return {"walk_m":walk.built_length_m,"plan_chainage_m":[d.x,d.y],"end_points_xz":[[a.x,a.y],[b.x,b.y]],
		"deck_kerb_rays":deck,"physical_cap_hits":guard_hits,"max_profile_error_mm":drift*1000.,
		"max_longitudinal_grade_percent":100.*float(walk.get_meta("maximum_longitudinal_grade",0.))}
