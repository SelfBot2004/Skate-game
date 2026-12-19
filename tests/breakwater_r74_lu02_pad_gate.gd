extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var instance := preload("res://art/bd04/freight/LU02FreightPadPreview.tscn").instantiate() as Node3D
	root.add_child(instance)
	await physics_frame
	await physics_frame
	var space := instance.get_world_3d().direct_space_state
	var failures: int = 0
	var count: int = 0
	for k in range(360):
		var az := TAU*k/360.0
		for y in [0.025, 0.85, 2.55]:
			var origin := Vector3(0,y,0)
			var ray := PhysicsRayQueryParameters3D.create(origin, origin+Vector3(cos(az),0,sin(az))*20)
			var hit := space.intersect_ray(ray)
			count += 1
			if hit.is_empty():
				failures += 1
	for z in [1.55, 2.2, 2.85]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.6,1,z), Vector3(7.5,1,z)))
		if hit.is_empty() or hit.collider.name != "StaffGateLocked":
			failures += 1
	var floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,0.3,0), Vector3(0,-1,0)))
	if floor.is_empty() or absf(floor.position.y) > 0.0005:
		failures += 1
	print("LU02 preview fence rays=", count, " gate rays=3 floor rays=1 failures=", failures)
	quit(0 if failures == 0 else 1)
