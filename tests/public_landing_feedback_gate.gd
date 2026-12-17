extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var errors: Array[String] = []
	var lab = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(lab)
	for i in 26:
		await physics_frame
	var r: SkateRider = lab.rider
	var flat := Vector3(-60.0, 0.0, 100.0)
	var trials := [[1.9, &"clean"], [6.0, &"sketchy"], [16.0, &"hard"]]
	var impacts: Array[float] = []
	for trial in trials:
		r.reset_at(flat + Vector3.UP * float(trial[0]))
		if not r.last_landing_quality.is_empty():
			errors.append("reset did not clear previous landing")
		for i in 240:
			await physics_frame
			if r.landings > 0:
				break
		for i in 10:
			await physics_frame
		impacts.append(r.last_impact_speed)
		if r.landings != 1 or r.last_landing_quality != trial[1] or not r.is_on_floor():
			errors.append("expected one grounded %s landing, got %s" % [trial[1],r.last_landing_quality])
		if not lab.stats.text.contains("Last landing: " + String(trial[1]).capitalize()):
			errors.append("HUD did not show %s" % trial[1])
	lab._spawn(0)
	for i in 10:
		await physics_frame
	if not r.last_landing_quality.is_empty() or not lab.stats.text.contains("Last landing: —"):
		errors.append("retry did not clear HUD")
	var yaw := SkateRider.landing_drift_degrees(Vector3.BACK * 8, Vector3.FORWARD, Vector3.UP)
	var crosswise := SkateRider.landing_drift_degrees(Vector3.RIGHT * 8, Vector3.FORWARD, Vector3.UP)
	if yaw > .01 or absf(crosswise - 90.0) > .01:
		errors.append("fakie and crosswise angles")
	print("PUBLIC_LANDING_FEEDBACK ",JSON.stringify({"errors":errors,"impact_mps":impacts}))
	lab.free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
