extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	for x in [-0.6, 0.6]:
		var body := StaticBody3D.new()
		body.position.x = x
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1, 1, 1)
		shape.shape = box
		body.add_child(shape)
		scene.add_child(body)
	await physics_frame
	await physics_frame
	var overlay := Engine.get_singleton("DebugDraw3D") if Engine.has_singleton("DebugDraw3D") else null
	var states: Array[bool] = []
	for x in [-0.4, 0.0, 0.4]:
		var above := Vector3(x, 1, 0)
		var below := Vector3(x, -1, 0)
		var hit := scene.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(above, below))
		states.append(not hit.is_empty())
		if overlay != null:
			overlay.draw_line(above, below if hit.is_empty() else hit.position, Color.RED if hit.is_empty() else Color.GREEN)
	print(JSON.stringify({"overlay": overlay != null, "native_hit": states}))
	quit(0 if states == [true, false, true] else 1)
