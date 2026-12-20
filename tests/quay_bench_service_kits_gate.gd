extends SceneTree
## Check the actual authored Y44 terrace, not a substitute bench or terrain.
const HOST := preload("res://examples/breakwater_r74/marine_repair/MarineRepairTerrace.tscn")
const KITS := preload("res://examples/breakwater_r74/quay_bench/QuayBenchServiceKits.tscn")
var errors: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors.append(label)

func bounds(node: Node3D) -> AABB:
	var box := AABB()
	var initialized := false
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var mm := mesh as MeshInstance3D
		var b: AABB = mm.global_transform * mm.get_aabb()
		box = box.merge(b) if initialized else b
		initialized = true
	return box

func strip_clearance(a: AABB, b: AABB) -> float:
	return maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x),
		maxf(a.position.z - b.end.z, b.position.z - a.end.z))

func run() -> void:
	var terrace := HOST.instantiate() as Node3D
	root.add_child(terrace)
	for step in 4: await physics_frame
	var old := terrace.find_children("*", "CollisionObject3D", true, false)
	var bench := terrace.get_node("WorkbenchTop") as StaticBody3D
	var bench_box := bounds(bench)
	var chest_box := bounds(terrace.get_node("MaintenanceToolChest"))
	ck(bench_box.has_volume(), "authoritative bench exists")
	ck(chest_box.has_volume(), "actual imported tool chest exists")
	ck(terrace.get_meta("host_id") == "Y44", "expected surveyed host")
	var kits := KITS.instantiate() as Node3D
	terrace.add_child(kits)
	for step in 4: await physics_frame
	var world := terrace.get_world_3d().direct_space_state
	var max_lift := 0.0
	var min_margin := INF
	var chest_margin := INF
	var support_rays := 0
	var triangle_count := 0
	for kit: Node3D in kits.get_children():
		var b := bounds(kit)
		ck(b.has_volume(), "custom geometry: " + str(kit.name))
		var margin := minf(minf(b.position.x - bench_box.position.x, bench_box.end.x - b.end.x),
			minf(b.position.z - bench_box.position.z, bench_box.end.z - b.end.z))
		min_margin = minf(min_margin, margin)
		ck(margin > .045, "whole kit inside workbench top footprint: " + str(kit.name))
		var c := strip_clearance(b, chest_box)
		chest_margin = minf(chest_margin, c)
		ck(c > .045, "free of original chest: " + str(kit.name))
		ck(b.end.y - bench_box.end.y < .15, "low profile: " + str(kit.name))
		for x in [b.position.x + .02, b.end.x - .02]:
			for z in [b.position.z + .02, b.end.z - .02]:
				var foot := Vector3(x, b.position.y, z)
				var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(
					foot + Vector3.UP * .25, foot - Vector3.UP * .08, 1))
				ck(not hit.is_empty() and hit.collider == bench, "actual bench support: " + str(foot))
				if hit.is_empty():
					continue
				support_rays += 1
				var lift := absf(hit.position.y - foot.y)
				max_lift = maxf(max_lift, lift)
				ck(lift < .001, "settled flush to actual bench: " + str(foot))
		for mesh: MeshInstance3D in kit.find_children("*", "MeshInstance3D", true, false):
			triangle_count += mesh.mesh.get_faces().size() / 3
	ck(kits.get_child_count() == 2, "both custom kits placed")
	ck(kits.find_children("*","CollisionObject3D",true,false).is_empty(), "no new collisions")
	ck(kits.find_children("*","Light3D",true,false).is_empty(), "no new active lights")
	ck(old == terrace.find_children("*","CollisionObject3D",true,false), "native bodies unchanged")
	print("QUAY_BENCH_KIT_GATE ", JSON.stringify({"checks":checks,"errors":errors,"placed":kits.get_child_count(),
		"support_rays":support_rays,"max_lift_m":max_lift,"min_surface_margin_m":min_margin,
		"min_chest_clearance_m":chest_margin,"triangles":triangle_count}))
	quit(int(not errors.is_empty()))
