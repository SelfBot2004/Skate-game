extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var failures: Array[String] = []
	for path: String in [
		"res://assets/library/dock/super-low-poly-container.glb",
		"res://assets/library/dock/crane.glb",
		"res://assets/library/dock/drain.glb",
		"res://assets/library/dock/forklift.glb",
		"res://models/skaters/athletic-static.glb"
	]:
		var asset := load(path) as PackedScene
		if asset == null:
			failures.append(path + " missing scene")
			continue
		var mesh := asset.instantiate()
		root.add_child(mesh)
		if not (mesh is MeshInstance3D) and mesh.find_children("*","MeshInstance3D",true,false).is_empty():
			failures.append(path + " no rendered mesh")
		mesh.free()
	var brick := load("res://assets/library/materials/harbour_brick_diffuse.jpg") as Texture2D
	if brick == null or brick.get_width()!=512: failures.append("brick texture")
	print("PUBLIC_ASSET_SHELF ",JSON.stringify({"models":5,"texture":1,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
