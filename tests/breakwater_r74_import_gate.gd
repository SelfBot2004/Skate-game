extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://examples/breakwater_r74/BreakwaterR74Assembly.tscn") as PackedScene
	if scene == null:
		push_error("R7 assembly did not load")
		quit(1)
		return
	var view := scene.instantiate() as Node3D
	root.add_child(view)
	await physics_frame
	await physics_frame
	var terrain = view.get_node_or_null("R74Terrain")
	var street = view.get_node_or_null("Street")
	var architecture := view.get_node_or_null("R71Architecture")
	var failures: Array[String] = []
	if terrain == null or not terrain.generated or terrain.faces.size() < 30000:
		failures.append("R7 terrain not present in combined scene")
	if street == null or terrain == null or not terrain.tie_generated or terrain.feather_faces.is_empty() or street.total_collision_triangles < 6000:
		failures.append("E01 road or non-overlapping terrain tie-in absent")
	if street != null:
		var road := street.get_node_or_null("E01 | crowned freight carriageway") as MeshInstance3D
		var finish: ShaderMaterial = null if road == null else road.material_override as ShaderMaterial
		if not finish is ShaderMaterial:
			failures.append("Missing E01 textured asphalt material binding")
		elif not finish.get_shader_parameter("asphalt_albedo") is Texture2D or not finish.get_shader_parameter("asphalt_detail") is Texture2D:
			failures.append("E01 asphalt source textures failed to resolve")
		else:
			var poses: Array[float] = [21.4, 37.3]
			var offsets: Array[float] = [-1.63, 2.34]
			var names: Array[String] = ["repair_a", "repair_b"]
			for i in 2:
				var expected: Vector3 = street.sample_position(poses[i], offsets[i], 0.0)
				var patch: Vector4 = finish.get_shader_parameter(names[i])
				if Vector2(patch.x, patch.y).distance_to(Vector2(expected.x, expected.z)) > 0.001 or patch.z <= 0.0 or patch.w <= 0.0:
					failures.append("Road repair mapped outside its authored position")
	if architecture == null or architecture.get_child_count() != 27:
		failures.append("Expected all 27 permanent architectural shells")
	else:
		for i in 27:
			var n := architecture.get_node_or_null("B%02d" % (i + 1)) as Node3D
			if n == null or not n.has_meta("source_record"):
				failures.append("Missing source record B%02d" % (i + 1))
				continue
			var metadata: Dictionary = n.get_meta("source_record")
			var b: Array = metadata.bounds
			var expected := Vector3((b[0] + b[2]) * .5, metadata.floor, (b[1] + b[3]) * .5)
			if n.global_position.distance_to(expected) > .001:
				failures.append("Shell is not at planned R7 origin")
	for path in [
		"res://examples/breakwater_r74/streets/E01_PC02.tscn",
		"res://art/bd04/freight/FreightYardDressing.tscn",
		"res://modules/breakwater_jump/component.tscn",
		"res://modules/breakwater_jump/preview.tscn"
	]:
		if load(path) as PackedScene == null:
			failures.append("Staged scene failed to load: " + path)
	print("BREAKWATER_R74_IMPORT ", JSON.stringify({
		"errors":failures,
		"generated_terrain_triangles": 0 if terrain == null else terrain.faces.size() / 3,
		"building_shells": 0 if architecture == null else architecture.get_child_count(),
		"staged_scenes":4
	}))
	quit(0 if failures.is_empty() else 1)
