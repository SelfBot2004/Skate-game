extends SceneTree
## Native rays distinguish exact intended guard from false-positive terrain hits;
## swept capsules probe both directions at the local carriageway/walk/edge levels.
const FIXTURE := preload("res://examples/breakwater_r74/road_batch/RoadBatchHolds.tscn")
var failed: Array[String] = []
var count := 0
var ray_hits := 0
var capsule_hits := 0
var min_clearance := INF

func _initialize() -> void:
	_run.call_deferred()

func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

func check(ok: bool, what: String) -> void:
	count += 1
	if not ok:
		failed.append(what)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass the opt-in road batch QA scene as the first script argument.")
		quit(2)
		return
	var source := load(args[0]) as PackedScene
	if source == null:
		quit(2)
		return
	var scene := source.instantiate()
	root.add_child(scene)
	var terrain := scene.get_node("R74Terrain")
	var kit := scene.get_node_or_null("RoadBatchHolds")
	if kit == null:
		kit = FIXTURE.instantiate()
		scene.add_child(kit)
	var capsule := CapsuleShape3D.new()
	capsule.radius = .19
	capsule.height = .50
	var mover := CharacterBody3D.new()
	mover.collision_layer = 0
	mover.collision_mask = 1
	mover.position = Vector3(0., 20., 0.)
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	mover.add_child(shape)
	root.add_child(mover)
	for i in 3:
		await physics_frame
	var loaded: Variant = terrain.get("road_rows")
	var road_rows: Array = loaded if loaded is Array else []
	check(not road_rows.is_empty() and kit.closed_ready and kit.installed.size() == 2 * road_rows.size(), "two actual installed guards per accepted span")
	var space := root.world_3d.direct_space_state
	for id: String in kit.installed:
		var spec: Dictionary = kit.installed[id]
		var along := Vector2(spec.axis.y, -spec.axis.x)
		var body: StaticBody3D = spec.body
		min_clearance = minf(min_clearance, spec.terminal_clearance)
		check(spec.terminal_clearance >= .018 and body.collision_layer == 1 and body.is_in_group("road_batch_terminal_guard"), id + " inside hard end")
		for ratio: float in [-.993, -.91, -.74, -.56, -.37, -.18, 0., .18, .37, .56, .74, .91, .993]:
			var local: float = spec.width * .5 * ratio
			var p: Vector2 = spec.xz + spec.axis * local
			for side: float in [-1., 1.]:
				for y: float in [.57, 1.03]:
					var start: Vector2 = p + along * side * .39
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(v3(start, spec.bottom + y), v3(p - along * side * .39, spec.bottom + y), 1))
					var ok: bool = not hit.is_empty() and hit.collider == body
					ray_hits += int(ok)
					check(ok, "%s %.3f entrance ray side %.0f y %.2f" % [id, ratio, side, y])
				if absf(ratio) > .91:
					continue
				var floor_y := -INF
				for lateral: float in [-.185, 0., .185]:
					for d: float in [.125, .18, .24, .30, .45, .60, .80, 1.05]:
						var q: Vector2 = p + spec.axis * lateral + along * side * d
						var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(v3(q, spec.bottom + 5.), v3(q, spec.bottom - 3.), 1, [body.get_rid()]))
						if not hit.is_empty():
							floor_y = maxf(floor_y, hit.position.y)
				var col := KinematicCollision3D.new()
				var from := v3(p + along * side * .96, floor_y + .265)
				var hit := is_finite(floor_y) and mover.test_move(Transform3D(Basis.IDENTITY, from), v3(-along * side * 1.92, 0.), col, .001)
				var stopped := hit and col.get_collider() == body and col.get_travel().length() < .9
				capsule_hits += int(stopped)
				check(stopped, "%s %.3f swept capsule side %.0f collider=%s travel=%.3f floor=%.3f" % [id, ratio, side, str(col.get_collider().name) if hit and col.get_collider() is Node else "none", col.get_travel().length() if hit else -1., floor_y])
	print("ROAD_BATCH_HOLDS_GATE ", JSON.stringify({"approved_spans": road_rows.size(), "guards": kit.installed.size(), "checks": count, "physical_rays": ray_hits, "swept_capsule_stops": capsule_hits, "minimum_guard_inside_hard_end_m": min_clearance if is_finite(min_clearance) else null, "failures": failed, "status": "PHYSICAL_CLOSED_PREVIEW" if failed.is_empty() else "CAP_GEOMETRY_NOT_APPROVED"}))
	quit(int(not failed.is_empty()))
