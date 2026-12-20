extends Node3D
## Visual service dressing only. No collision, drain, roadway, gate or enclosed entrance.
const Layout := preload("res://examples/breakwater_r74/custom_rail_waste/placements.json")
const Meshes := preload("res://examples/breakwater_r74/custom_rail_waste/rail_waste_meshes.gd")
const Plan := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
var installed := false
var reason := ""
var maximum_support_error_m := 0.0


func _ready() -> void:
	install.call_deferred()


func ray(at: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 5, at - Vector3.UP * 4, 1)
	return get_world_3d().direct_space_state.intersect_ray(query)


func install() -> void:
	if installed or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var terrain := get_node_or_null("../R74Terrain")
	if terrain == null or terrain.get("generated") != true:
		reason = "Native R74 macro formation is required"
		return
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(Plan))
	if not plan is Dictionary:
		reason = "Authoritative plan missing"
		return
	var found := false
	for site: Dictionary in plan.items:
		if site.id == Layout.data.host:
			found = site.bounds == Layout.data.required_bounds
			break
	if not found:
		reason = "Authoritative WST17 bounds changed"
		return

	for i in range(3):
		await get_tree().physics_frame
	var checked: Array[Dictionary] = []
	for row: Dictionary in Layout.data.placements:
		var size: Array = Layout.data.types[row.type].size_xyz
		var central := ray(Vector3(row.xz[0], 0.0, row.xz[1]))
		if central.is_empty() or str(central.collider.name) != "MacroFormationCollision" or central.normal.y < .99:
			reason = "Incorrect ground owner or steep ground: " + row.id
			return
		var aligned := Transform3D(Basis(Quaternion(Vector3.UP, central.normal)), central.position)
		for dx: float in [-.5,0,.5]:
			for dz: float in [-.5,0,.5]:
				var corner := aligned * Vector3(dx * size[0], 0, dz * size[2])
				var sample := ray(corner)
				if sample.is_empty() or sample.collider != central.collider:
					reason = "Incorrect footprint support: " + row.id
					return
				var error := absf(sample.position.y - corner.y)
				if error > .025:
					reason = "Footprint does not rest on terrain: " + row.id
					return
				maximum_support_error_m = maxf(maximum_support_error_m,error)
		checked.append({"row":row,"transform":aligned})

	var shared_screen := Meshes.screen()
	for item in checked:
		var row: Dictionary = item.row
		var prop := MeshInstance3D.new()
		prop.name = row.id
		prop.mesh = shared_screen if row.type == "screen" else Meshes.sorting_cart(row.trim)
		prop.transform = item.transform
		prop.set_meta("operation",row.purpose)
		prop.set_meta("host",Layout.data.host)
		add_child(prop)
	installed = true
