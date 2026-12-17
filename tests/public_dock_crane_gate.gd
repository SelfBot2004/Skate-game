extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var asset := preload("res://assets/library/dock/procedural/electric_crane.tscn").instantiate()
	root.add_child(asset)
	var count := asset.get_child_count()
	asset.call("build")
	var repeated := asset.get_child_count()
	var meshes := asset.find_children("*", "MeshInstance3D", true, false)
	var batches := asset.find_children("*", "MultiMeshInstance3D", true, false)
	var colliders := asset.find_children("*", "CollisionObject3D", true, false)
	var ok := count > 10 and repeated == count and meshes.size() + batches.size() > 10 and colliders.is_empty()
	print("PUBLIC_DOCK_CRANE pass=", ok, " meshes=", meshes.size(), " batches=", batches.size())
	asset.free()
	quit(0 if ok else 1)
