extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var sc := preload("res://examples/breakwater_r74/w6_native/W6NativeClosed.tscn").instantiate()
	root.add_child(sc)
	var s:=sc.get_node("Street/Held W6") as Node3D
	var t:=sc.get_node("Terrain/StreetUnionFeatherCollision") as Node3D
	var rows := {}
	for actor:Node3D in [s,t]:
		var v := PackedVector3Array()
		for node:Node in actor.find_children("*","CollisionShape3D",true,false):
			for q:Vector3 in node.shape.get_faces():
				v.append(node.to_global(q))
		rows[String(actor.name)]=Array(v).map(func(q): return [q.x,q.y,q.z])
	var f:=FileAccess.open("user://w6_seam_shape.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(rows))
	f.close()
	print(ProjectSettings.globalize_path("user://w6_seam_shape.json"))
	quit()
