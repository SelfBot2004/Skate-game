extends SceneTree
const SCENE := "res://examples/breakwater_r74/BreakwaterR74WeighbridgeDetailQA.tscn"
const CELL := AABB(Vector3(-196.00, .8739, 157.9999), Vector3(10.45,2.75,4.65))

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := (load(SCENE) as PackedScene).instantiate() as Node3D
	root.add_child(scene)
	for tick: int in 6:
		await physics_frame
	var kit := scene.get_node_or_null("B10InteriorDetails") as Node3D
	if kit==null:
		push_error("Missing B10 interior kit")
		quit(2)
		return
	var errors: Array[String] = []
	var items := kit.find_children("*", "MeshInstance3D", true, false)
	var item_bounds := AABB()
	for object in items:
		var mesh := object as MeshInstance3D
		var bounds := mesh.global_transform * mesh.get_aabb()
		item_bounds = bounds if not item_bounds.has_volume() else item_bounds.merge(bounds)
		if not CELL.encloses(bounds):
			errors.append(String(mesh.name))
	var existing := kit.find_children("*", "CollisionObject3D", true, false).size()
	var ray := PhysicsRayQueryParameters3D.create(Vector3(-183.35,1.70,157),Vector3(-186.45,1.70,157),1)
	var hit := scene.get_world_3d().direct_space_state.intersect_ray(ray)
	var held := not hit.is_empty() and str(hit.collider.name) == "ClosedPreviewDoor"
	var ok := errors.is_empty() and existing==0 and items.size()>=50 and held
	print("B10_INTERIOR ",JSON.stringify({"pass":ok,"custom_mesh_parts":items.size(),"assemblies":kit.get_child_count(),"inset_visual_bounds":str(item_bounds),"violations":errors,"collision_changes":existing,"closed_staff_door":held}))
	quit(0 if ok else 1)
