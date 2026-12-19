extends SceneTree
## Verify the wall-mounted copy is native, points into the freight frontage,
## and adds no collision/traffic behavior.
const SCENE := "res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn"

func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	var resource := load(SCENE) as PackedScene
	if resource == null:
		push_error("Missing B10/Y08 scene")
		quit(2)
		return
	var map := resource.instantiate() as Node3D
	root.add_child(map)
	for k in 7:
		await physics_frame
		await process_frame
	var plate := map.get_node_or_null("B10StaffIsolationPlate") as Node3D
	if plate == null:
		push_error("B10 staff sign not installed")
		quit(2)
		return
	var basis := plate.global_basis.z
	var point := plate.global_position
	var copy := (plate.get_node("Notice") as Label3D).text
	var good := plate.find_children("*", "CollisionObject3D", true, false).is_empty()
	good = good and plate.find_children("*", "Light3D", true, false).is_empty()
	good = good and basis.dot(Vector3.RIGHT) > 0.999 and copy == "WEIGHING SUSPENDED"
	# Meter offsets spread across sign face; hit the existing real brick wall,
	# not a new collider or transparent door/window opening.
	var hits := 0
	var worst := 0.0
	for uz: float in [-0.25, 0.0, 0.25]:
		for uy: float in [-0.15, 0.0, 0.15]:
			var p := point + Vector3(0, uy, uz)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.RIGHT * 0.30, p - Vector3.RIGHT * 0.35, 1)
			var hit := map.get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty() and absf(hit.position.x + 185.0) < 0.002:
				hits += 1
				worst = maxf(worst, p.x - hit.position.x)
	good = good and hits == 9 and worst <= 0.011
	print("B10_SIGNAGE ", JSON.stringify({"passed": good, "wall_contact_probes": hits, "plate_wall_gap_m": worst, "text": copy, "has_no_collision_objects": plate.find_children("*", "CollisionObject3D", true, false).is_empty()}))
	quit(0 if good else 1)
