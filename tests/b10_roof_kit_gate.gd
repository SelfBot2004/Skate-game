extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var base := (load("res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn") as PackedScene).instantiate()
	root.add_child(base)
	for i in range(5):
		await physics_frame
	var office: Node3D = base.get_node("R71Architecture/B10")
	var original := office.get_node("RoofEnvelope") as MeshInstance3D
	var packed := load("res://examples/breakwater_r74/b10_roof/B10RoofKit.tscn") as PackedScene
	var kit := packed.instantiate() as Node3D
	base.add_child(kit)
	var errors := 0
	var checks := 0
	var parts := kit.find_children("*","MeshInstance3D",true,false)
	var bounds := Rect2(-202.15,150.68,17.3,12.47)
	for part in parts:
		checks += 3
		if not part.get_meta("original_render_only",false) or part.mesh == null or part.material_override == null:
			errors += 1
		var aabb: AABB = part.get_aabb()
		var contains := true
		var height := true
		for i in range(8):
			var vertex: Vector3 = part.to_global(aabb.get_endpoint(i))
			contains = contains and bounds.has_point(Vector2(vertex.x,vertex.z))
			height = height and vertex.y > 1.00 and vertex.y < 4.95
		errors += int(not contains) + int(not height)
	checks += 8
	errors += int(not kit.installed) + int(kit.piece_count != parts.size()) + int(parts.size() < 100)
	errors += int(not kit.find_children("*","CollisionObject3D",true,false).is_empty())
	errors += int(not original.visible or original.get_parent() != office)
	errors += int(kit.get_node_or_null("NorthRainwater/WestRainwaterStack/CappedEnd") == null)
	errors += int(kit.get_node_or_null("NorthRainwater/EastRainwaterStack/CappedEnd") == null)
	var unattached := packed.instantiate() as Node3D
	root.add_child(unattached)
	errors += int(unattached.installed or unattached.get_child_count() > 0)
	print("B10 roof: %d parts, %d/%d assertions, %d issues" % [parts.size(),checks-errors,checks,errors])
	quit(int(errors > 0))
