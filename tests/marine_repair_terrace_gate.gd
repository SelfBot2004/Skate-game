extends SceneTree
const PREVIEW := preload("res://examples/breakwater_r74/marine_repair/MarineRepairTerraceQA.tscn")
var errors: Array[String] = []
var checks := 0
func _initialize() -> void:
	run.call_deferred()
func ck(value: bool, label: String) -> void:
	checks += 1
	if not value: errors.append(label)
func floor_at(world: PhysicsDirectSpaceState3D, x: float, z: float, exclude: Array[RID] = []) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 18, z), Vector3(x, -5, z), 1, exclude))
func probe(node: Node3D, points: Array[Vector2]) -> Array:
	var world := node.get_world_3d().direct_space_state
	var values: Array = []
	for p in points:
		var h := floor_at(world, p.x, p.y)
		values.append([] if h.is_empty() else [str(node.get_path_to(h.collider)), h.position.y])
	return values
func box_record(b: AABB) -> Array:
	return [[b.position.x, b.position.y, b.position.z], [b.end.x, b.end.y, b.end.z]]
func run() -> void:
	var points: Array[Vector2] = []
	for z: float in [244., 245., 246., 248., 253., 254., 257., 258., 260.]:
		for x: float in [-480., -475., -470., -467., -463., -460., -457., -453., -449., -445., -440., -435.]:
			points.append(Vector2(x, z))
	var after := PREVIEW.instantiate() as Node3D
	var lane := after.get_node("Pass4MarineRepair") as Node3D
	lane.owner = null
	after.remove_child(lane)
	root.add_child(after)
	for ii in 8: await physics_frame
	var surfaces := probe(after, points)
	var original_bodies := after.find_children("*", "StaticBody3D", true, false)
	after.add_child(lane)
	for ii in 8: await physics_frame
	var world := after.get_world_3d().direct_space_state
	var preserved := probe(after, points)
	for ii in points.size():
		ck(not surfaces[ii].is_empty() and preserved[ii] == surfaces[ii], "Y44 traversal control " + str(points[ii]))
	for body: Node in original_bodies: ck(is_instance_valid(body) and after.is_ancestor_of(body), "Inherited body " + str(body.name))
	var native_bounds := {}
	var triangles := 0
	var placed := 0
	var new_bodies := lane.find_children("*", "StaticBody3D", true, false)
	var excluded: Array[RID] = []
	for b: StaticBody3D in new_bodies: excluded.append(b.get_rid())
	var max_support_error := 0.
	for n: Node3D in lane.get_children():
		var box := AABB()
		var aggregate := false
		if n.scene_file_path.ends_with(".glb"):
			placed += 1
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				var b := m.global_transform * m.get_aabb()
				box = box.merge(b) if aggregate else b
				aggregate = true
				triangles += m.mesh.get_faces().size() / 3
			ck(aggregate, "Actual imported mesh " + n.name)
			ck(n.find_children("*", "CollisionObject3D", true, false).is_empty(), "No source collision or hidden interactive physics " + n.name)
			if n.name in ["ServiceWeldingTrolley", "ServiceStorageCart", "SpareLineCrate"]:
				var h := floor_at(world, box.get_center().x, box.get_center().z, excluded)
				var error := INF if h.is_empty() else absf(box.position.y - h.position.y)
				max_support_error = maxf(max_support_error, error)
				ck(error < .035, "Mesh ground contact " + n.name + ": " + str(error))
		elif n is StaticBody3D:
			var s := n.get_node("Shape") as CollisionShape3D
			var shape := s.shape as BoxShape3D
			box = AABB(n.global_position - shape.size * .5, shape.size)
			aggregate = true
			var hv := PhysicsPointQueryParameters3D.new()
			hv.position = box.get_center()
			hv.collision_mask = 1
			var inside := false
			for hit: Dictionary in world.intersect_point(hv, 8):
				if hit.collider == n: inside = true
			ck(inside, "Native contact surface " + n.name)
			if "TimberFoot" in n.name or "WorkbenchLeg" in n.name:
				for dx: float in [-.4, .4]:
					for dz: float in [-.4, .4]:
						var h := floor_at(world, n.position.x + dx * box.size.x, n.position.z + dz * box.size.z, excluded)
						var error := INF if h.is_empty() else absf(box.position.y - h.position.y)
						max_support_error = maxf(max_support_error, error)
						ck(error < .035, "Loaded support " + n.name + ": " + str(error))
		if aggregate:
			ck(box.position.x > -483 and box.end.x < -430 and box.position.z > 243 and box.end.z < 260, "Contained in planned Y44 " + n.name)
			native_bounds[n.name] = box_record(box)
	var rib: Node3D = lane.get_node("HauledOutInspectionRIB")
	var kept: Node3D = rib.find_child("body", true, false)
	ck(kept is MeshInstance3D, "Imported principal hull mesh")
	if not kept is MeshInstance3D:
		push_error(str(errors))
		quit(1)
		return
	for n: String in ["BowKeelRubber", "AftKeelRubber"]:
		var support := lane.get_node(n) as StaticBody3D
		var top := support.position.y + (support.get_node("Shape").shape as BoxShape3D).size.y * .5
		var hull_keel := (kept.global_transform * (kept as MeshInstance3D).get_aabb()).position.y
		ck(absf(hull_keel - top) < .001, "Imported body keel meets " + n)
	ck(placed == 5, "All 5 real premade placements")
	ck(after.find_children("*", "StaticBody3D", true, false).size() == original_bodies.size() + new_bodies.size(), "Only authored static equipment bodies added")
	print("MARINE_REPAIR_TERRACE_GATE " + JSON.stringify({"checks": checks, "errors": errors, "native_bounds": native_bounds, "premade_count": placed, "placed_triangles": triangles, "original_static_bodies": original_bodies.size(), "added_static_bodies": new_bodies.size(), "control_probes": points.size(), "max_support_delta_m": max_support_error}))
	quit(0 if errors.is_empty() else 1)
