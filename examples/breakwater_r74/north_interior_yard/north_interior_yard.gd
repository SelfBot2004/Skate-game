extends Node3D
## Opt-in only. Uses unchanged approved GLBs; adds no RID/collision.
const LAYOUT := "res://examples/breakwater_r74/north_interior_yard/placements.json"
var installed: Array[Dictionary] = []

static func _bounds(n: Node3D, tr := Transform3D.IDENTITY) -> AABB:
	var box := AABB()
	if n is MeshInstance3D and n.mesh:
		box = tr * n.get_aabb()
	for child in n.get_children():
		if child is Node3D:
			var sub := _bounds(child, tr * child.transform)
			if sub.has_volume():
				box = box.merge(sub) if box.has_volume() else sub
	return box

func install(terrain_sampler: Callable) -> bool:
	if not installed.is_empty() or not terrain_sampler.is_valid():
		return false
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var prefabs := {}
	for key: String in plan.types:
		var source: Dictionary = plan.types[key]
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(source.asset, state) != OK:
			return false
		var node := doc.generate_scene(state) as Node3D
		var bounds := _bounds(node, node.transform)
		if not bounds.has_volume():
			return false
		prefabs[key] = {"node": node, "box": bounds}
	for row: Dictionary in plan.placements:
		var src: Dictionary = prefabs[row.type]
		var b: AABB = src.box
		var point := Vector2(row.xz[0], row.xz[1])
		var y: float = terrain_sampler.call(point)
		var anchor := Node3D.new()
		anchor.name = row.id
		anchor.position = Vector3(point.x, y, point.y)
		anchor.rotation.y = deg_to_rad(row.yaw_deg)
		var centre := b.get_center()
		for index in int(row.count):
			var instance: Node3D = src.node.duplicate()
			instance.position += Vector3(-centre.x, -b.position.y + index * b.size.y, -centre.z)
			anchor.add_child(instance)
		add_child(anchor)
		installed.append({"id": row.id, "host": row.host, "aabb": _bounds(anchor, anchor.transform),
			"native_size": b.size, "ground": y, "count": row.count})
	for p: Dictionary in prefabs.values():
		p.node.free()
	return true
