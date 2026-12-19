extends SceneTree

const FIXTURE := preload("res://examples/breakwater_r74/j17_qa/ClosedJ17GradeQA.tscn")
var failures: Array[String] = []
var counts := {"floor": 0, "outside_floor": 0, "cap_ray": 0, "cap_capsule": 0, "portal_datum": 0}
var max_error := 0.0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok and failures.size() < 20:
		failures.append(label)


func _run() -> void:
	var pad = FIXTURE.instantiate()
	root.add_child(pad)
	await physics_frame
	await physics_frame
	if not is_instance_valid(pad.road) or pad.caps.size() != 3:
		push_error("J17 fixture did not build")
		quit(1)
		return
	var space := root.world_3d.direct_space_state
	var cap_ids: Array[RID] = []
	for cap: StaticBody3D in pad.caps.values():
		cap_ids.append(cap.get_rid())
	for ix in range(330, 465):
		for iz in range(-20, 161):
			var p := Vector2((ix + 0.37) * 0.1, (iz + 0.71) * 0.1)
			var ray := PhysicsRayQueryParameters3D.create(
				Vector3(p.x, 1.5, p.y), Vector3(p.x, -0.5, p.y), 1, cap_ids)
			var hit := space.intersect_ray(ray)
			var inside := Geometry2D.is_point_in_polygon(p, pad.outline)
			if inside:
				counts.floor += 1
				check(hit.get("collider") == pad.road, "floor %s" % p)
				if not hit.is_empty():
					max_error = maxf(max_error, absf(hit.position.y - pad.height_at(p)))
					check(hit.normal.y > 0.999, "normal %s" % p)
			else:
				counts.outside_floor += 1
				check(hit.is_empty(), "floor outside %s" % p)
	var area := 0.0
	for i in range(0, pad.triangles.size(), 3):
		var a: Vector2 = pad.outline[pad.triangles[i]]
		var b: Vector2 = pad.outline[pad.triangles[i+1]]
		var c: Vector2 = pad.outline[pad.triangles[i+2]]
		area += absf((b-a).cross(c-a)) * 0.5
	check(absf(area - pad.record.area_m2) < 0.001, "triangle area")
	for label: String in pad.record.portals:
		var portal: Dictionary = pad.record.portals[label]
		var p := Vector2(portal.xz[0], portal.xz[1])
		var into := Vector2(portal.inward_xz[0], portal.inward_xz[1])
		var cross := Vector2(-into.y, into.x)
		counts.portal_datum += 1
		check(absf(pad.height_at(p) - portal.datum_y_m) < 0.00001, "datum " + label)
		for j in range(-8, 9):
			var midpoint: Vector2 = p + cross * (portal.half_width_m - 0.25) * j / 8.0
			var front := midpoint + into * 0.8
			var back := midpoint - into * 0.5
			var y: float = portal.datum_y_m + 0.6
			var start := Vector3(front.x, y, front.y)
			var finish := Vector3(back.x, y, back.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, finish))
			counts.cap_ray += 1
			check(hit.get("collider") == pad.caps[label], "ray cap %s %d" % [label, j])
			var capsule := CapsuleShape3D.new()
			capsule.radius = 0.18
			capsule.height = 0.75
			var sweep := PhysicsShapeQueryParameters3D.new()
			sweep.shape = capsule
			sweep.transform = Transform3D(Basis.IDENTITY, start)
			sweep.motion = finish - start
			sweep.exclude = [pad.road.get_rid()]
			counts.cap_capsule += 1
			check(space.intersect_shape(sweep).is_empty(), "cap start inside %s %d" % [label,j])
			var motion := space.cast_motion(sweep)
			check(motion.size() == 2 and motion[0] > 0.40 and motion[0] < 0.55,
				"cap capsule %s %d %s" % [label, j, motion])
	check(max_error < 0.00010, "floor height error")
	print("J17_CLOSED_GRADE ", JSON.stringify({"counts": counts, "failures": failures,
		"max_floor_error_m": max_error, "mesh_triangle_area_m2": area, "closed": true}))
	quit(0 if failures.is_empty() else 1)
