extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var packed := load("res://examples/map_assets/pumpworks.tscn") as PackedScene
	if packed == null:
		quit(1)
		return
	var preview := packed.instantiate()
	root.add_child(preview)
	await physics_frame
	await physics_frame
	var map := preview.get_node("Spillway") as Node3D
	var errors: Array[String] = []
	var markers := preview.find_children("*", "Label3D", true, false)
	var meshes := map.find_children("*", "MeshInstance3D", true, false)
	if not map.get("built") or meshes.size() < 25 or markers.size() < 3:
		errors.append("geometry or wayfinding missing")
	if not map.has_node("BatchedRooftopFanSkids") or not map.has_node("BatchedPumpHouseIntake"):
		errors.append("pump house visuals missing")
	for path: String in ["res://art/materials/park_ground.tres", "res://art/materials/ramp_concrete.tres"]:
		var material := load(path) as StandardMaterial3D
		if material == null or material.albedo_texture == null:
			errors.append("material texture missing: " + path)
	var targets: Array[Vector3] = [
		Vector3(-8,18,-66), Vector3(15,18,-66), Vector3(-8,3.2,18),
		Vector3(-8,3.8,36), Vector3(11,0.85,99), Vector3(28,0,111)]
	var state := map.get_world_3d().direct_space_state
	var hits := PackedFloat32Array()
	for p: Vector3 in targets:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 29, p - Vector3.UP * 0.5)
		var hit := state.intersect_ray(q)
		if hit.is_empty():
			errors.append("missing collision at " + str(p))
			continue
		var point: Vector3 = hit.position
		hits.append(point.y)
		if absf(point.y - p.y) > 0.06:
			errors.append("incorrect collision height at " + str(p) + ": " + str(point.y))
	var count := map.get_child_count()
	map.build()
	map.install_apron_preview()
	if map.get_child_count() != count:
		errors.append("repeated initialization duplicated geometry")
	print("PUBLIC_PUMPWORKS_ASSETS ", JSON.stringify({"errors": errors, "meshes": meshes.size(), "markers": markers.size(), "contact_heights": hits}))
	preview.free()
	quit(0 if errors.is_empty() else 1)
