extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var blue_ok := _check("res://models/skaters/trellis-skater.glb", 7831, 33108)
	var goth_ok := _check("res://models/skaters/trellis-goth.glb", 8972, 36894)
	var draft_ok := _check("res://models/skaters/trellis-draft.glb", 7234, 31290)
	quit(0 if blue_ok and goth_ok and draft_ok else 1)

func _check(path: String, source_vertices: int, source_indices: int) -> bool:
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("TRELLIS GLB did not import")
		return false
	var asset := scene.instantiate()
	root.add_child(asset)
	var skeletons := asset.find_children("*", "Skeleton3D", true, false)
	var meshes := asset.find_children("*", "MeshInstance3D", true, false)
	if skeletons.size() != 1 or meshes.size() != 1:
		push_error("Expected one skeleton and one skinned mesh")
		return false
	var rig := skeletons[0] as Skeleton3D
	var visual := meshes[0] as MeshInstance3D
	var mesh := visual.mesh as ArrayMesh
	var surface := mesh.surface_get_arrays(0)
	var material := mesh.surface_get_material(0) as StandardMaterial3D
	var vertex_count: int = surface[Mesh.ARRAY_VERTEX].size()
	var passed := rig.get_bone_count() == 17 and rig.find_bone("pelvis") >= 0 and rig.find_bone("ankle_l") >= 0
	passed = passed and visual.skin != null and visual.skin.get_bind_count() == 17
	passed = passed and absi(vertex_count - source_vertices) <= 100 and surface[Mesh.ARRAY_INDEX].size() == source_indices
	passed = passed and surface[Mesh.ARRAY_BONES].size() == vertex_count * 4 and surface[Mesh.ARRAY_WEIGHTS].size() == vertex_count * 4
	passed = passed and material != null and material.albedo_texture != null
	var upper_arm := rig.find_bone("shoulder_l")
	var wrist := rig.find_bone("wrist_l")
	if upper_arm >= 0 and wrist >= 0:
		var before := rig.get_bone_global_pose(wrist).origin
		rig.set_bone_pose_rotation(upper_arm, Quaternion(Vector3.FORWARD, 0.4))
		rig.force_update_all_bone_transforms()
		passed = passed and before.distance_to(rig.get_bone_global_pose(wrist).origin) > 0.05
	else:
		passed = false
	print("TRELLIS_ASSET_IMPORT ", path.get_file(), " pass=", passed)
	asset.free()
	return passed
