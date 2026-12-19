extends SceneTree
const Prefab := preload("res://examples/breakwater_r74/service_art/QuaysideEquipmentQAPreview.tscn")
const Authored := preload("res://examples/breakwater_r74/service_art/quayside_equipment.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var n := Prefab.instantiate() as Node3D
	root.add_child(n)
	await process_frame
	var obj := n.get_node("ArtOnlyEquipment") as Node3D
	var errors: Array[String] = []
	var tris := 0
	var meshes := 0
	var min_v := Vector3(INF,INF,INF)
	var max_v := Vector3(-INF,-INF,-INF)
	if not obj.find_children("*", "CollisionObject3D", true, false).is_empty():
		errors.append("Art introduced colliders")
	if not obj.find_children("*", "CollisionShape3D", true, false).is_empty():
		errors.append("Art introduced collision shapes")
	for ch: MeshInstance3D in obj.find_children("*", "MeshInstance3D", true, false):
		var faces := ch.mesh.get_faces()
		tris += faces.size() / 3
		meshes += 1
		for p: Vector3 in faces:
			min_v = min_v.min(p)
			max_v = max_v.max(p)
	if meshes != 8 or tris < 600 or tris > 4800:
		errors.append("Unexpected batches or triangle count")
	if min_v.x < Authored.BOUNDS.position.x-.001 or max_v.x > Authored.BOUNDS.end.x+.001 or min_v.z < Authored.BOUNDS.position.y-.001 or max_v.z > Authored.BOUNDS.end.y+.001 or min_v.y < -.002 or max_v.y > 1.6:
		errors.append("Equipment art exceeds prescribed local envelope")
	if obj.get_meta("public_release",true):
		errors.append("Art-only status missing")
	print(JSON.stringify({"errors":errors,"batches":meshes,"triangles":tris,"min_v":str(min_v),"max_v":str(max_v),"colliders":0}))
	quit(0 if errors.is_empty() else 1)
