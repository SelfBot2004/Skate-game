extends SceneTree
const HOST := "res://examples/breakwater_r74/w6_b01_walk/W6B01GatehouseTeeClosedQA.tscn"
var errors: Array = []
var checks := 0

func _initialize() -> void: run.call_deferred()
func ck(good: bool, what: Variant) -> void:
	checks+=1
	if not good: errors.append(what)
func ray(w: PhysicsDirectSpaceState3D,a: Vector3,b: Vector3,skip: Array[RID]=[]) -> Dictionary:
	return w.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,skip))

func run() -> void:
	var map := (load(HOST) as PackedScene).instantiate() as Node3D
	var gap := map.get_node("W6B01PanelProtectedGap") as Node3D
	gap.owner=null
	map.remove_child(gap)
	root.add_child(map)
	for n in 36: await physics_frame
	var w := map.get_world_3d().direct_space_state
	var terrain := map.get_node("R74Terrain")
	var old := map.get_node("RoadBatchHolds")
	var west := map.get_node("W6B01North") as Node3D
	var east := map.get_node("W6B01South") as Node3D
	ck(west.installed and east.installed and west.caps.size()==2 and east.caps.size()==2,"both prior decks and all panels installed")
	ck(old.closed_ready and old.installed.size()==80,"80 old road holds")
	if not errors.is_empty():
		print("W6_B01_PREINSTALL_BLOCK ",JSON.stringify(errors))
		quit(2)
		return
	var hold_signatures: Dictionary = {}
	for id: String in old.installed:
		hold_signatures[id]=old.installed[id].footprint.duplicate()
	var caps: Array = west.caps+east.caps
	var all_original: Dictionary = {}
	var queries: Array = []
	var readings: Array = []
	for cap: StaticBody3D in caps:
		var shape := cap.get_child(0) as CollisionShape3D
		all_original[cap]=[cap.global_transform,(shape.shape as BoxShape3D).size,shape.disabled]
		var along:=shape.global_basis.x
		var across:=shape.global_basis.z
		for u:float in [-1.,-.5,0.,.5,1.]:
			var p := shape.global_position+across*u+Vector3.UP*.08
			for dir:float in [-1.,1.]:
				var a:=p+along*dir*.20
				var b:=p-along*dir*.20
				var h:=ray(w,a,b)
				ck(not h.is_empty() and h.collider==cap,["old panel first hit",str(cap.get_path()),u,dir])
				queries.append([a,b])
				readings.append(h)
	var before: Array = []
	var probes: Array[Vector3] = []
	for z:float in [-69.,-67.,-65.,-63.,-61.53,-58.47,-58.,-57.,-55.,-51.]:
		for u:float in [-1.12,-.85,-.45,0.,.45,.85,1.12]:
			var p:=Vector3(-327.+u,terrain.macro_y(Vector2(-327.+u,z)),z)
			probes.append(p)
			before.append(ray(w,p+Vector3.UP*.30,p-Vector3.UP*.20))
	var door := map.get_node("R71Architecture/B01/west/ClosedPreviewDoor") as StaticBody3D
	var normal := door.get_parent().global_basis.z as Vector3
	var door_a := door.global_position+normal*.6
	var door_b := door.global_position-normal*.15
	var door_before:=ray(w,door_a,door_b)
	ck(door_before.get("collider")==door,"original closed B01 door first hit")
	map.add_child(gap)
	for n in 36: await physics_frame
	ck(ray(w,door_a,door_b)==door_before,"original B01 closed door exact after join")
	ck(gap.installed and gap.exact_pins==18 and gap.caps.is_empty() and absf(gap.built_length_m-3.)<.0001,"literal ring match and 3.00 m new deck")
	if not gap.installed:
		print("W6_B01_INSTALL_BLOCK ",JSON.stringify(errors))
		quit(3)
		return
	ck(old.closed_ready and old.installed.size()==80,"old road closures remain active")
	for id:String in hold_signatures: ck(old.installed[id].footprint==hold_signatures[id],["exact old closure",id])
	for cap:StaticBody3D in all_original:
		var shape:=cap.get_child(0) as CollisionShape3D
		ck([cap.global_transform,(shape.shape as BoxShape3D).size,shape.disabled]==all_original[cap],"exact original panel dimensions")
	for i in queries.size(): ck(ray(w,queries[i][0],queries[i][1])==readings[i],["retained panel hit",i])
	for i in probes.size(): ck(ray(w,probes[i]+Vector3.UP*.30,probes[i]-Vector3.UP*.20)==before[i],["retained old floor",i])
	var deck:=0
	var peel:=0
	var worst:=0.
	var d: Vector2=gap.limits()
	var skip: Array[RID] = [gap.pavement_body.get_rid()]
	for i in 24:
		var s:=d.x+(float(i)+.37)*.125
		for u:float in [-1.11,-.96,-.72,-.2,.2,.72,.96,1.11]:
			var p:Vector2=gap.point_at(s,u)
			var h:float=gap.top_y(s,u)
			var a:=Vector3(p.x,h+.24,p.y)
			var b:=Vector3(p.x,h-.24,p.y)
			var hit:=ray(w,a,b)
			ck(not hit.is_empty() and hit.collider==gap.pavement_body and absf(hit.position.y-h)<.005,["native gap support",s,u])
			if not hit.is_empty(): worst=maxf(worst,absf(hit.position.y-h))
			deck+=1
			var second:=ray(w,a,b,skip)
			ck(not second.is_empty() and second.collider.name=="MacroFormationCollision",["original substrate retained",s,u])
			peel+=1
	for z:float in [-61.50,-58.50]:
		for u:float in [-1.11,-.92,-.55,0.,.55,.92,1.11]:
			for s:float in [-.002,.002]:
				var v:=Vector2(-327.-u,z+s)
				var p:=Vector3(v.x,terrain.macro_y(v)+.116,v.y)
				var h:=ray(w,p+Vector3.UP*.23,p-Vector3.UP*.22)
				var expected: Node3D = west.pavement_body if z+s< -61.50 else (east.pavement_body if z+s> -58.50 else gap.pavement_body)
				ck(not h.is_empty() and h.collider==expected,["both seam support owners",z,s,u])
	print("W6_B01_PROTECTED_GAP ",JSON.stringify({"walk_m":gap.built_length_m,"joined_floor_m":west.built_length_m+gap.built_length_m+east.built_length_m,
		"checks":checks,"failure_count":errors.size(),"errors":errors.slice(0,22),"deck_rays":deck,"macro_peel_rays":peel,
		"guard_rays":queries.size(),"old_floor_rays":before.size(),"original_road_caps":hold_signatures.size(),
		"same_ring_pins":gap.exact_pins,"original_b01_door_exact":true,"max_error_mm":worst*1000.,"scope":"all original interior and exterior panels remain; no traversal or public release"}))
	quit(int(not errors.is_empty()))
