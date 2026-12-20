extends SceneTree
const MAP := preload("res://examples/breakwater_r74/w6_b01_walk/W6B01GatehouseApproachQA.tscn")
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
	var map := MAP.instantiate() as Node3D
	var walks := [map.get_node("W6B01North"),map.get_node("W6B01South")]
	for walk: Node3D in walks:
		walk.owner=null
		map.remove_child(walk)
	root.add_child(map)
	for i in 12: await physics_frame
	var terrain := map.get_node("R74Terrain")
	var holds := map.get_node("RoadBatchHolds")
	var world := map.get_world_3d().direct_space_state
	ck(holds.closed_ready and holds.installed.size()==80 and terrain.batch_rejected.is_empty(),"all 80 original holds")
	ck(map.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one original macro owner")
	var inherited: Dictionary = {}
	for id: String in holds.installed:
		inherited[id]=holds.installed[id].footprint.duplicate()
	# Reserved leg between the two independently capped pieces remains the original ground.
	var controls: Array[Vector2] = [Vector2(-327.,-60.),Vector2(-327.,-70.5),Vector2(-327.,-49.75)]
	for walk: Node3D in walks:
		var bounds: Vector2=walk.limits()
		var n:=roundi((bounds.y-bounds.x)/.25)
		for i in n:
			for d: float in [-1.38,1.38]:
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
	var door := map.get_node_or_null("R71Architecture/B01/west/ClosedPreviewDoor") as Node3D
	ck(door!=null,"original closed B01 threshold is present")
	var door_probe: PhysicsRayQueryParameters3D
	var door_baseline: Dictionary
	if door!=null:
		var point:=door.global_position
		var normal: Vector3=door.get_parent().global_basis.z
		door_probe=PhysicsRayQueryParameters3D.create(point+normal*.6,point-normal*.15,1)
		door_baseline=world.intersect_ray(door_probe)
		ck(not door_baseline.is_empty() and door_baseline.collider==door,"original door is a closed collision owner")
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
	if door_probe!=null:
		ck(world.intersect_ray(door_probe)==door_baseline,"closed B01 door contact unchanged")
	var totals:=0.
	var spans:Array[Dictionary]=[]
	for i in 2:
		var row:=check_span(walks[i],world,[8.25,8.][i])
		spans.append(row)
		totals+=float(row["walk_m"])
	ck(absf(totals-16.25)<.001,"exact total measured pavement length")
	print("W6_B01_WALK ",JSON.stringify({"checks":checks,"errors":failures.slice(0,25),"failure_count":failures.size(),
		"walk_m":totals,"clear_width_m":2.,"retained_road_caps":inherited.size(),
		"retained_approach_and_side_rays":controls.size(),"retained_native_roadway_rays":road_controls.size(),"retained_b01_closed_door":door!=null and not door_baseline.is_empty(),"spans":spans}))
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
			for u: float in [-1.1,-.92,-.52,-.08,.13,.54,.94,1.1]:
				var p: Vector2=walk.point_at(s,u)
				var h: float=walk.top_y(s,u)
				var hit:=ray(world,p,h,guards)
				var delta:=absf(hit.position.y-h) if not hit.is_empty() else INF
				ck(not hit.is_empty() and hit.collider==walk.pavement_body and delta<.005,["native deck or kerb",s,u])
				if delta<INF: drift=maxf(drift,delta)
				deck+=1
		for j in walk.caps.size():
			var s: float=d.x+.22 if j==0 else d.y-.22
			for u: float in [-1.135,-.9,-.43,0.,.43,.9,1.135]:
				for sign: float in [-1.,1.]:
					for lift: float in [.3,.8]:
						var h: float=walk.top_y(s,u)+lift
						var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(v(walk.point_at(s+sign*.32,u),h),v(walk.point_at(s-sign*.32,u),h),1))
						var ok: bool=not hit.is_empty() and hit.collider==walk.caps[j]
						ck(ok,["physical two-way hold",j,u,sign,lift])
						guard_hits+=int(ok)
	var a: Vector2=walk.axis(d.x)
	var b: Vector2=walk.axis(d.y)
	return {"walk_m":walk.built_length_m,"limits_world_z_m":[d.x,d.y],"end_points_xz":[[a.x,a.y],[b.x,b.y]],
		"deck_kerb_rays":deck,"physical_cap_hits":guard_hits,"max_profile_error_mm":drift*1000.,
		"max_longitudinal_grade_percent":100.*float(walk.get_meta("maximum_longitudinal_grade",0.))}
