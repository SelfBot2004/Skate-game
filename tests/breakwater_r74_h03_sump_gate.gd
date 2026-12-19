extends SceneTree
## The visual cover is welded to known floor triangles, never a hole.
const SCENE := preload("res://examples/breakwater_r74/BreakwaterR74H03BowlQA.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene := SCENE.instantiate()
	root.add_child(scene)
	for i in 3: await physics_frame
	var sump := scene.get_node("H03SumpDetail")
	var owner := scene.get_node("R74Terrain/H03Bowl/Collision")
	if not sump.installed:
		printerr("Closed H03 sump view missing")
		quit(2)
		return
	var failures := []
	var surface := sump.get_node("SetInCastIronCover") as MeshInstance3D
	var verts: PackedVector3Array = surface.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var world := root.world_3d.direct_space_state
	var contact := PackedVector3Array()
	for i in 2:
		var next := PackedVector3Array()
		for j in range(0,verts.size(),3):
			var at := surface.to_global((verts[j]+verts[j+1]+verts[j+2])/3.)
			var cast := world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.06,at-Vector3.UP*.06,1))
			if cast.is_empty() or cast.collider!=owner or absf(at.y-cast.position.y-sump.OFFSET)>.00006:
				failures.append(["surface",at])
			else:
				next.append(cast.position)
		if i==0:
			contact = next
			surface.hide()
			await physics_frame
		elif next!=contact:
			failures.append("visual cover changed native collision")
	var seabed := world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-183,1.,194),Vector3(-183,-6.,194),1))
	if seabed.is_empty() or seabed.collider!=owner or absf(seabed.position.y+5.291)>.00001:
		failures.append("sealed bottom missing")
	if not sump.find_children("*","CollisionShape3D",true,false).is_empty() or contact.size()!=sump.triangle_count:
		failures.append("decorative cover changed physics")
	print("R74_H03_SUMP ",JSON.stringify({"positions_checked":contact.size(),"exact_a_b":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
