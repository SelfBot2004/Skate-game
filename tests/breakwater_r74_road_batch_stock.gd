extends "res://tests/breakwater_r74_closed_surveyed_road_native_ride.gd"
## Reuses unchanged stock rider checks. One centreline held approach each way
## and (only on sufficiently long spans) one measured coast each way.
var span_id := ""

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass the opt-in road batch QA scene as the first argument, optional span IDs follow.")
		quit(2)
		return
	var packed := load(args[0]) as PackedScene
	if packed == null:
		quit(2)
		return
	scene = packed.instantiate() as Node3D
	root.add_child(scene)
	for i in 3:
		await step()
	terrain = scene.get_node("R74Terrain") as Node3D
	var loaded: Variant = terrain.get("road_rows")
	var published_rows: Array = loaded if loaded is Array else []
	var kit := scene.get_node_or_null("RoadBatchHolds")
	if published_rows.is_empty() or kit == null or not kit.closed_ready:
		printerr("Missing accepted geometry or complete native caps")
		quit(2)
		return
	var summary: Array[Dictionary] = []
	var strict := 0
	var stopped := 0
	var held := 0
	var support_losses := 0
	var trials := 0
	var filter := args.slice(1)
	guard_group = "road_batch_terminal_guard"
	for row: Dictionary in published_rows:
		span_id = row.id
		if not filter.is_empty() and not span_id in filter:
			continue
		west_s = row.start_m
		east_s = row.end_m
		half_width = float(row.width_m) * .5
		if east_s - west_s < 8.:
			summary.append({"id": span_id, "status": "too short for independent stock approach"})
			continue
		paving = terrain.get_node_or_null(span_id + "Carriageway/Collision") as StaticBody3D
		# Query the real interior support too, so a renamed native body does
		# not silently accept inherited terrain instead of this exact surface.
		var witness := ground(center((west_s + east_s) * .5), 4., -4.)
		if paving == null and not witness.is_empty() and witness.collider is StaticBody3D and witness.collider.get_parent().name == span_id + "Carriageway":
			paving = witness.collider
		if paving == null or witness.is_empty() or witness.collider != paving:
			summary.append({"id": span_id, "status": "missing exact carriageway support"})
			issues.append(span_id + " missing exact carriageway support")
			continue
		route_xz.clear()
		stations.clear()
		var station_count := ceili((east_s - west_s) * 2.)
		for i in station_count + 1:
			var s := lerpf(west_s, east_s, float(i) / station_count)
			stations.append(s)
			route_xz.append(xz(center(s)))
		var span_results: Array[Dictionary] = []
		for case: Dictionary in trial_cases(east_s - west_s):
			var dir:float=case.dir
			var kind:String=case.kind
			var result:=await ride(dir,case.speed,case.side,kind)
			if kind=="held":
				var expected := span_id + ("StartHold" if dir < 0. else "EndHold")
				var exact: bool = bool(result.get("guard_contact", false)) and expected in result.get("side_contacts", [])
				result["exact_guard"] = exact
				if not exact:
					result.errors.append("did not contact this span's expected guard")
					result.pass = false
				held += 1
				stopped += int(exact and result.get("stopped", false))
			span_results.append(result)
		for result: Dictionary in span_results:
			trials += 1
			strict += int(result.pass)
			support_losses += int(result.get("floor_losses", 0))
			if not result.pass:
				issues.append(span_id + " " + result.name + " " + str(result.errors))
		summary.append({"id": span_id, "trials": span_results})
	print("ROAD_BATCH_STOCK ", JSON.stringify({"stock_controller": true, "span_count": summary.size(), "trial_count": trials, "strict_pass": strict, "exact_guard_stops": stopped, "held_trials": held, "floor_flags": support_losses, "issues": issues, "spans": summary}))
	quit(int(not issues.is_empty() or trials == 0))

func center(s: float) -> Vector3:
	return terrain.batch_center_at(span_id, clampf(s, west_s, east_s))

func at(s: float, u: float) -> Vector3:
	var v := center(s)
	var normal: Vector2 = terrain.batch_right_at(span_id, clampf(s, west_s, east_s))
	return v + Vector3(normal.x * u, 0., normal.y * u)


func trial_cases(length_m:float)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for dir:float in [-1.,1.]:
		result.append({"dir":dir,"speed":2.24,"side":0.,"kind":"held"})
		if length_m>=15.8:
			result.append({"dir":dir,"speed":3.32,"side":0.,"kind":"coast"})
	return result
