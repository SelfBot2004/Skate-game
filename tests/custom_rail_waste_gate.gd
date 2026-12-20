extends SceneTree
const Terrain := preload("res://examples/breakwater_r74/terrain/breakwater_terrain.gd")
const Overlay := preload("res://examples/breakwater_r74/custom_rail_waste/RailWaste.tscn")
const Layout := preload("res://examples/breakwater_r74/custom_rail_waste/placements.json")

var checks := 0
var failed: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed.append(label)


func ray(p: Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5, p - Vector3.UP * 4, 1))


func run() -> void:
	var host := Node3D.new()
	var land := Terrain.new()
	land.name = "R74Terrain"
	host.add_child(land)
	root.add_child(host)
	for i in range(3):
		await physics_frame
	var points: Array[Vector3] = []
	for row: Dictionary in Layout.data.placements:
		points.append(Vector3(row.xz[0], 0, row.xz[1]))
	# North staff lane and eastern approach, neighbouring held Y42 and W404.
	for x: float in [-427.5, -426.5, -424.0, -421.5, -419.0, -417.0, -415.5]:
		for z: float in [77.5, 80.75, 81.75, 89.5, 90.5]:
			points.append(Vector3(x, 0, z))
	for x: float in [-419.0, -417.0, -415.5]:
		for z: float in [83.0, 84.0, 85.5]:
			points.append(Vector3(x, 0, z))
	var before: Array[Dictionary] = []
	for p in points:
		before.append(ray(p))
		check(not before.back().is_empty(), "original support exists " + str(p))
	var collision_count := host.find_children("*","CollisionObject3D",true,false).size()
	var props := Overlay.instantiate()
	host.add_child(props)
	for i in range(8):
		await physics_frame
	check(props.get("installed") == true, "mount: " + str(props.get("reason")))
	check(props.get_child_count() == 6, "exact instance count")
	check(host.find_children("*","CollisionObject3D",true,false).size() == collision_count, "same collision objects")
	for i in points.size():
		check(ray(points[i]) == before[i], "unchanged floor query " + str(points[i]))
	for row: Dictionary in Layout.data.placements:
		var m := props.get_node_or_null(NodePath(row.id)) as MeshInstance3D
		if m == null:
			check(false, "missing prop " + row.id)
			continue
		check(m.mesh.get_surface_count() >= 3 and m.mesh.get_surface_count() <= 4, "batched per-material model " + row.id)
		var visual := m.get_aabb()
		var limit: Array = Layout.data.types[row.type].size_xyz
		check(visual.size.length() > 1.0, "nonempty visible geometry " + row.id)
		check(visual.position.y >= -.01 and visual.position.y < .02, "base on the ground " + row.id)
		for i in range(8):
			var p := visual.get_endpoint(i)
			check(absf(p.x) <= float(limit[0])*.5 and p.y <= float(limit[1])
				and absf(p.z) <= float(limit[2])*.5, "visual envelope " + row.id + " " + str(p))

	print("CUSTOM_RAIL_WASTE_GATE " + JSON.stringify({"scope":"authoritative_macro_only",
		"checks":checks,"failed":failed,"positions":props.get_child_count(),
		"unchanged_rays":points.size(),
		"maximum_support_error_mm":float(props.get("maximum_support_error_m"))*1000.}))
	quit(int(not failed.is_empty()))
