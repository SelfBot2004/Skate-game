extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var fixture := (load("res://scenes/r74_hero_fixture.tscn") as PackedScene).instantiate()
	root.add_child(fixture)
	await physics_frame
	var errors: Array[String] = []
	for id in ["A15","H01","H02"]:
		var node := fixture.get_node_or_null(id)
		if node == null:
			errors.append("Missing "+id)
			continue
		var meshes := node.find_children("*","MeshInstance3D",true,false)
		var colliders := node.find_children("*","CollisionShape3D",true,false)
		if meshes.is_empty() or colliders.is_empty():
			errors.append("Missing geometry/collision "+id)
		if id != "A15" and not meshes.is_empty():
			var bounds: AABB = meshes[0].mesh.get_aabb()
			var target := 12.0 if id == "H01" else 8.0
			if absf(bounds.size.y-target)>0.001:
				errors.append("Incorrect height "+id)
	print(JSON.stringify({"fixture":"R74","errors":errors}))
	quit(0 if errors.is_empty() else 1)
