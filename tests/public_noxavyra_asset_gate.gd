extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://models/skaters/noxavyra.glb") as PackedScene
	if scene == null:
		push_error("Skater GLB did not import")
		quit(1)
		return
	var asset := scene.instantiate()
	root.add_child(asset)
	var skeletons := asset.find_children("*", "Skeleton3D", true, false)
	var meshes := asset.find_children("*", "MeshInstance3D", true, false)
	if skeletons.size() != 1 or meshes.size() != 1:
		push_error("Expected one skeleton and one skinned mesh")
		quit(1)
		return
	var rig := skeletons[0] as Skeleton3D
	var visual := meshes[0] as MeshInstance3D
	var mesh := visual.mesh as ArrayMesh
	var surface := mesh.surface_get_arrays(0)
	var material := mesh.surface_get_material(0) as StandardMaterial3D
	var vertex_count: int = surface[Mesh.ARRAY_VERTEX].size()
	var passed := rig.get_bone_count() == 17 and rig.find_bone("pelvis") >= 0 and rig.find_bone("ankle_l") >= 0
	passed = passed and visual.skin != null and visual.skin.get_bind_count() == 17
	passed = passed and vertex_count >= 18502 and vertex_count <= 20500 and surface[Mesh.ARRAY_INDEX].size() == 43197
	passed = passed and surface[Mesh.ARRAY_BONES].size() == vertex_count * 4 and surface[Mesh.ARRAY_WEIGHTS].size() == vertex_count * 4
	passed = passed and material != null and material.albedo_texture != null and material.albedo_texture.get_size() == Vector2(1024, 1024)
	var upper_arm := rig.find_bone("shoulder_l")
	var wrist := rig.find_bone("wrist_l")
	if upper_arm >= 0 and wrist >= 0:
		var before := rig.get_bone_global_pose(wrist).origin
		rig.set_bone_pose_rotation(upper_arm, Quaternion(Vector3.FORWARD, 0.4))
		rig.force_update_all_bone_transforms()
		passed = passed and before.distance_to(rig.get_bone_global_pose(wrist).origin) > 0.05
	else:
		passed = false
	print("NOXAVYRA_ASSET_IMPORT pass=", passed)
	quit(0 if passed else 1)
