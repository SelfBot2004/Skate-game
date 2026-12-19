extends SceneTree
const MAP := preload("res://examples/breakwater_r74/road_batch/NorthServiceRoadBatchQA.tscn")
const ALLOW := "res://examples/breakwater_r74/road_batch/north_service_phase2.json"
var checks := 0
var errors: Array[String] = []

func _initialize() -> void: run.call_deferred()
func ck(ok:bool,label:String) -> void:
	checks+=1
	if not ok: errors.append(label)

func run() -> void:
	var scene := MAP.instantiate() as Node3D
	root.add_child(scene)
	for i in 8: await physics_frame
	var terrain := scene.get_node("R74Terrain")
	var world := scene.get_world_3d().direct_space_state
	var specs: Array = JSON.parse_string(FileAccess.get_file_as_string(ALLOW)).spans
	ck(terrain.batch_rejected.is_empty(), "No allowlist rows rejected: "+str(terrain.batch_rejected))
	ck(is_equal_approx(float(terrain.stats.get("batch_length_m",0.)), 615.25),"Every authored interval installed")
	var caps := scene.get_node("RoadBatchHolds")
	ck(caps.closed_ready, "Shared terminal barriers installed")
	var caps_exclude: Array[RID] = []
	for panel: StaticBody3D in caps.find_children("*","StaticBody3D",true,false):
		ck(panel.is_in_group("road_batch_terminal_guard"), "Panel excluded only from terrain rays: "+str(panel.name))
		if panel.is_in_group("road_batch_terminal_guard"): caps_exclude.append(panel.get_rid())
	ck(caps_exclude.size()==2*terrain.road_rows.size(), "Two physical terminal panels per isolated ribbon")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Single inherited macro")
	for part: String in ["Pass4Rail","Pass4Arrival","Pass4Pump","Pass4Quarter","Pass4MarineRepair"]:
		ck(scene.has_node(part),"Existing premade placements present: "+part)
	var max_delta := 0.
	var hard := 0.
	var rays := 0
	var cap_overhead_rays := 0
	var exterior_rays := 0
	var row_reports := []
	for row: Dictionary in terrain.road_rows:
		var id: String = row.id
		if not id.begins_with("NorthService"): continue
		var width := float(row.width_m)
		ck(is_equal_approx(width,7.3), "Full surveyed asphalt width "+id)
		ck(row.section == "maintenance" and is_equal_approx(row.left_pave_m-width*.5,.34) and is_equal_approx(row.right_pave_m-width*.5,.34), "Two 0.18 m paved service shoulders, no claimed footway "+id)
		var a := float(row.start_m)
		var b := float(row.end_m)
		var body := terrain.get_node(id+"Carriageway/Collision") as StaticBody3D
		ck(body!=null,"Actual installed asphalt body "+id)
		var count := ceili((b-a)*2.)
		var part_delta := 0.
		hard+=b-a
		for i in range(count):
			var s := lerpf(a,b,(float(i)+.5)/count)
			var center: Vector3 = terrain.batch_center_at(id,s)
			var right: Vector2 = terrain.batch_right_at(id,s)
			for u: float in [-width*.49,-width*.25,0.,width*.25,width*.49]:
				var p := Vector2(center.x,center.z)+right*u
				var expected := float(terrain.batch_surface_y(id,s,u))
				var from := Vector3(p.x,expected+2.,p.y)
				var to := Vector3(p.x,expected-2.,p.y)
				var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1))
				if not hit.is_empty() and hit.collider.is_in_group("road_batch_terminal_guard"):
					cap_overhead_rays += 1
					hit = world.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,caps_exclude))
				rays+=1
				ck(not hit.is_empty() and hit.collider==body,id+" asphalt support @ "+str(Vector2(s,u)))
				if not hit.is_empty():
					var delta := absf(hit.position.y-expected)
					part_delta=maxf(part_delta,delta)
					ck(delta<.014,id+" floor expected vs ray @ "+str(Vector2(s,u)))
		# Preserve the exact former cross-slice failures and adjacent real floor.
		if id=="NorthServiceN01S03700":
			for s: float in [38.475,38.49,38.5,38.51,38.525]:
				var c: Vector3 = terrain.batch_center_at(id,s)
				var dir: Vector2 = terrain.batch_right_at(id,s)
				for u: float in [4.485,4.49,4.5,4.51,4.525,4.54]:
					var p := Vector2(c.x,c.z)+dir*u
					var expected: float = terrain.macro_y(p)
					var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(
						Vector3(p.x,expected+2.,p.y),Vector3(p.x,expected-2.,p.y),1,caps_exclude))
					exterior_rays+=1
					ck(not hit.is_empty() and hit.collider.name=="MacroFormationCollision"
						and absf(hit.position.y-expected)<.014, "N01 exterior macro retained @ "+str(Vector2(s,u)))
		max_delta=maxf(max_delta,part_delta)
		row_reports.append({"id":id,"road":row.road,"from_m":a,"to_m":b,"width_m":width,"section":row.section,"native_asphalt_rays":count*5,"max_ray_delta_m":part_delta})
	ck(row_reports.size()==specs.size() and is_equal_approx(hard,30.5), "All four additional northern ribbons installed")
	print("NORTH_SERVICE_ROAD_BATCH_GATE "+JSON.stringify({"errors":errors,"checks":checks,"hard_length_m":hard,"hard_rays":rays,"exterior_macro_rays":exterior_rays,"caps_verified":caps_exclude.size(),"overhead_cap_rays":cap_overhead_rays,"max_ray_delta_m":max_delta,"rows":row_reports}))
	quit(0 if errors.is_empty() else 1)
