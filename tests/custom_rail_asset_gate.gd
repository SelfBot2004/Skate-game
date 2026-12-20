extends SceneTree
const Map := "res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn"
const Macro := preload("res://examples/breakwater_r74/terrain/breakwater_terrain.gd")
const Platform := preload("res://examples/breakwater_r74/rail_platform_assets/Y41RailPlatformAssets.tscn")
const Dress := preload("res://examples/breakwater_r74/custom_rail/Rail.tscn")
const Layout := preload("res://examples/breakwater_r74/custom_rail/placements.json")
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)


func query_floor(p: Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5.0, p - Vector3.UP * 4.0, 1))


func run() -> void:
	var focused := OS.get_cmdline_user_args().has("--rail-subset")
	var map: Node3D
	if focused:
		map = Node3D.new()
		var land := Macro.new()
		land.name = "R74Terrain"
		map.add_child(land)
		var legacy := Platform.instantiate()
		legacy.name = "Pass4Rail"
		map.add_child(legacy)
	else:
		var packed := load(Map) as PackedScene
		if packed == null:
			push_error("Missing Pass4 preview")
			quit(1)
			return
		map = packed.instantiate() as Node3D
	root.add_child(map)
	var baseline := map.get_node_or_null("Pass4Rail")
	if baseline == null:
		push_error("Pass4 scene failed to mount")
		quit(1)
		return
	for i in range(12):
		await physics_frame

	check(baseline.get("installed") and baseline.get_child_count() == 14, "legacy Y41 group count")
	var survey: Array[Vector3] = []
	for row: Dictionary in Layout.data.placements:
		survey.append(Vector3(row.xz[0], 0.0, row.xz[1]))
	# Rail-front strip, north approach, canopy, and neighbouring held Y42.
	for x: float in [-475.6, -473.0, -471.35]:
		for z: float in [4.0, 9.0, 17.0, 25.0, 32.0, 38.0, 54.0, 63.0]:
			survey.append(Vector3(x, 0.0, z))
	for x: float in [-470.6, -468.5, -467.0]:
		for z: float in [4.0, 30.0, 33.0, 36.0]:
			survey.append(Vector3(x, 0.0, z))
	for x: float in [-429.0, -418.0, -405.0]:
		for z: float in [11.0, 40.0, 74.0]:
			survey.append(Vector3(x, 0.0, z))

	var before: Array[Dictionary] = []
	for p in survey:
		before.append(query_floor(p))
	var previously := map.find_children("*", "CollisionObject3D", true, false).size()
	var dressing := Dress.instantiate()
	map.add_child(dressing)
	for i in range(10):
		await physics_frame
	check(dressing.get("installed") == true, "native placement: " + str(dressing.get("reason")))
	check(dressing.get_child_count() == Layout.data.placements.size(), "exact model count")
	check(previously == map.find_children("*", "CollisionObject3D", true, false).size(), "unchanged collision object count")
	for i in range(survey.size()):
		check(query_floor(survey[i]) == before[i], "unchanged physics ray " + str(survey[i]))

	for row: Dictionary in Layout.data.placements:
		var prop := dressing.get_node_or_null(NodePath(row.id)) as Node3D
		if prop == null:
			check(false, "missing prop " + row.id)
			continue
		var meshes := prop.find_children("*", "MeshInstance3D", true, false)
		check(not meshes.is_empty(), "visible model " + row.id)
		var size: Array = Layout.data.types[row.type].size_xyz
		for m: MeshInstance3D in meshes:
			for i in range(8):
				var q := prop.to_local(m.to_global(m.get_aabb().get_endpoint(i)))
				check(absf(q.x) < size[0] * 0.5 + 0.015 and absf(q.z) < size[2] * 0.5 + 0.015
					and q.y >= -0.015 and q.y < size[1] + 0.015, "mesh envelope " + row.id + " " + str(q))

	print("CUSTOM_RAIL_GATE " + JSON.stringify({
		"scope": "macro_and_y41" if focused else "full_pass4",
		"checks": checks, "failed": failures, "positions": dressing.get_child_count(),
		"unchanged_physics_rays": survey.size(),
		"maximum_support_error_mm": float(dressing.get("maximum_support_error_m")) * 1000.0
	}))
	quit(int(not failures.is_empty()))
