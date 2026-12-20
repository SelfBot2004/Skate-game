extends Node3D
## Extra held-side rail stores. Visual only; never replaces a floor or opens access.
const Layout := preload("res://examples/breakwater_r74/custom_rail/placements.json")
var installed := false
var reason := ""
var maximum_support_error_m := 0.0


func _ready() -> void:
	install.call_deferred()


func ground_at(p: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5.0, p - Vector3.UP * 4.0, 1)
	return get_world_3d().direct_space_state.intersect_ray(query)


func install() -> void:
	if installed or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var terrain := get_node_or_null("../R74Terrain")
	var baseline := get_node_or_null("../Pass4Rail")
	if terrain == null or baseline == null:
		reason = "Mount as identity sibling of Pass4Rail and R74Terrain"
		return
	for i in range(8):
		if baseline.get("installed") == true:
			break
		await get_tree().physics_frame
	if terrain.get("generated") != true or baseline.get("installed") != true:
		reason = "Held platform or terrain unavailable"
		return

	var prepared: Array[Dictionary] = []
	for row: Dictionary in Layout.data.placements:
		var original := Vector3(row.xz[0], 0.0, row.xz[1])
		var hit := ground_at(original)
		if hit.is_empty() or str(hit.collider.name) != "MacroFormationCollision" or hit.normal.y < 0.99:
			reason = "Missing approved support: " + row.id
			return
		var spec: Dictionary = Layout.data.types[row.type]
		var scene := load(spec.asset) as PackedScene
		if scene == null:
			reason = "Missing existing project asset: " + row.id
			return
		var basis := Basis(Vector3.UP, deg_to_rad(float(row.yaw_deg)))
		basis = Basis(Quaternion(Vector3.UP, hit.normal)) * basis
		var resting := Transform3D(basis, hit.position)
		var half := Vector2(spec.size_xyz[0], spec.size_xyz[2]) * 0.5
		for i: float in [-1.0, 0.0, 1.0]:
			for j: float in [-1.0, 0.0, 1.0]:
				var corner := resting * Vector3(i * half.x, 0.0, j * half.y)
				var sample := ground_at(corner)
				if sample.is_empty() or sample.collider != hit.collider or absf(corner.y - sample.position.y) > 0.025:
					reason = "Asset footprint leaves supported platform: " + row.id
					return
				maximum_support_error_m = maxf(maximum_support_error_m, absf(corner.y - sample.position.y))
		prepared.append({"row": row, "scene": scene, "transform": resting})

	# Check every model before adding any children, so a failed mount is atomic.
	var props: Array[Node3D] = []
	for item in prepared:
		var prop := (item.scene as PackedScene).instantiate() as Node3D
		if prop == null or not prop.find_children("*", "CollisionObject3D", true, false).is_empty():
			if prop != null:
				prop.free()
			for old in props:
				old.free()
			reason = "Source is not a visual-only Node3D: " + item.row.id
			return
		prop.name = item.row.id
		prop.transform = item.transform
		prop.set_meta("yard", Layout.data.host)
		prop.set_meta("operation", item.row.purpose)
		props.append(prop)
	for prop in props:
		add_child(prop)
	installed = true
