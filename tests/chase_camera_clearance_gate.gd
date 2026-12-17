extends SceneTree
const Clearance := preload("res://scripts/chase_camera_clearance.gd")
func _initialize() -> void:
	call_deferred("_run")
func _box(parent: Node, pos: Vector3, size: Vector3, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = layer
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body
func _run() -> void:
	var ignored := _box(root, Vector3(0, 1.25, 0), Vector3.ONE * .5, 1)
	var other := _box(root, Vector3(0, 1.25, -1), Vector3.ONE * .3, 2)
	var wall := _box(root, Vector3(0, 1.25, -3), Vector3(4, 4, .4), 1)
	var anchor := Vector3(0, 1.25, 0)
	var eye := Vector3(0, 1.25, -6)
	await physics_frame
	await physics_frame
	var clip := Clearance.new()
	var result := clip.resolve(root.world_3d.direct_space_state, anchor, eye, ignored.get_rid(), 1, 1.0/60)
	var inward := result.z > -2.7 and result.z < -2.1
	wall.queue_free()
	await process_frame
	await physics_frame
	await physics_frame
	var release := clip.resolve(root.world_3d.direct_space_state, anchor, eye, ignored.get_rid(), 1, 1.0/60)
	var gradual := release.z < result.z and release.z > -5
	var restored := release
	for i in 100:
		restored = clip.resolve(root.world_3d.direct_space_state, anchor, eye, ignored.get_rid(), 1, 1.0/60)
	var exact: bool = restored.distance_to(eye) < 0.005
	clip.reset()
	var ignore_mask := clip.resolve(root.world_3d.direct_space_state, anchor, eye, ignored.get_rid(), 2, 1.0/60)
	var mask_ok := ignore_mask.z > -0.85 and other.is_inside_tree()
	print("CHASE_CLEARANCE inward=", inward, " z=", result.z, " gradual=", gradual, " restored=", exact, " mask=", mask_ok)
	quit(0 if inward and gradual and exact and mask_ok else 1)
