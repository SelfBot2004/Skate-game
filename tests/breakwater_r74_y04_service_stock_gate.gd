extends SceneTree

const QA = preload("res://examples/breakwater_r74/y04_service_stock/WorkshopsQA.tscn")
const STOCK = preload("res://examples/breakwater_r74/y04_service_stock/Workshops.tscn")

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)

func _run() -> void:
	var detached := STOCK.instantiate()
	root.add_child(detached)
	await physics_frame
	_check(not detached.installed and detached.get_child_count() == 0, "Missing workshop host must fail closed")
	detached.free()

	var scene := QA.instantiate()
	root.add_child(scene)
	var yard := scene.get_node("WorkshopDressing")
	var stock := scene.get_node("Workshops")
	var terrain := scene.get_node("Y04Terrain")
	_check(terrain.survey_ok and terrain.generated and yard.installed, "Original host valid")
	var baseline := scene.find_children("*", "CollisionShape3D", true, false)
	var state := root.world_3d.direct_space_state
	await physics_frame
	await physics_frame
	var samples: Array[Vector2] = []
	var heights: Array[Vector3] = []
	for rect: Array in yard.plan.clear_internal_xz:
		for i in 13:
			for j in 9:
				var x := lerpf(rect[0]+0.1, rect[2]-0.1, i/12.)
				var z := lerpf(rect[1]+0.1, rect[3]-0.1, j/8.)
				var p := Vector2(x,z)
				var h := _floor(state,p)
				_check(not h.is_empty() and h.collider.name == &"WorkshopApronSurface", "Original protected corridor is clear: %s" % p)
				samples.append(p)
				heights.append(h.get("position", Vector3.ZERO))
	for i in 4:
		await physics_frame
	_check(stock.installed and stock.footprints.size() == 7, "All seven assets mounted")
	var shape_delta := scene.find_children("*", "CollisionShape3D", true, false).size() - baseline.size()
	_check(shape_delta == 7, "Exactly one new proxy per prop")
	for shape: Node in baseline:
		_check(is_instance_valid(shape) and scene.is_ancestor_of(shape), "Existing collider preserved")
	for i in samples.size():
		var h := _floor(state,samples[i])
		_check(not h.is_empty() and h.collider.name == &"WorkshopApronSurface" and h.position == heights[i],
				"Protected corridor ray unchanged: %s" % samples[i])
	for body: StaticBody3D in stock.get_children():
		var rect: Rect2 = body.get_meta("survey_rect_xz")
		var hit := _floor(state,rect.get_center())
		_check(hit.get("collider") == body, "Proxy matches actual placement: %s" % body.name)
		_check(body.find_children("*", "MeshInstance3D", true, false).size() > 0, "Asset contains visible meshes: %s" % body.name)
	var gate_y: float = terrain.macro(-89.22,215.)+1.2
	var lock_ray := PhysicsRayQueryParameters3D.create(Vector3(-88.22,gate_y,215.), Vector3(-90.22,gate_y,215.), 1)
	var gate := state.intersect_ray(lock_ray)
	_check(not gate.is_empty() and String(gate.collider.name).begins_with("LockedGateLeaf"), "Original service gate stays shut")
	print("Y04_SERVICE_STOCK ", JSON.stringify({
		"checks":checks,"failures":failures,"placed":stock.get_child_count(),"new_proxies":shape_delta,
		"protected_corridor_probes":samples.size(),"placement_rejection":stock.placement_rejection,"art_ground_variation_m":stock.maximum_foot_gap,
	}))
	quit(0 if failures.is_empty() else 1)

func _floor(state: PhysicsDirectSpaceState3D, p: Vector2) -> Dictionary:
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,8.,p.y),Vector3(p.x,-8.,p.y),1))
