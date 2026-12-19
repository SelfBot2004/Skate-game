extends SceneTree
const Concrete := preload("res://art/bd04/practice/concrete_albedo.webp")
const Asphalt := preload("res://examples/breakwater_r74/streets/e01_asphalt.gdshader")
const Aggregate := preload("res://art/bd04/asphalt033/surface_4k.webp")
const AsphaltDetail := preload("res://art/bd04/asphalt033/normal_roughness_4k.webp")
const Finish := preload("res://examples/breakwater_r74/streets/e01_concrete_finish.gdshader")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var errors: Array[String] = []
	var checked := 0
	var pavement: Dictionary = {}
	var repair_centres_checked := 0
	for variant: String in ["E01_PC02", "E01_PC02_Expanded"]:
		var street = (load("res://examples/breakwater_r74/streets/%s.tscn" % variant) as PackedScene).instantiate()
		root.add_child(street)
		var views: Array[Node] = street.get_children()
		for view: Node in views:
			if not view is MeshInstance3D:
				continue
			var name_str := String(view.name)
			var is_road := name_str.begins_with("E01 |")
			var role := -1.0
			if name_str.begins_with("Two clear"): role = 0.0
			if name_str.begins_with("HB2"): role = 1.0
			if name_str.begins_with("K3-03"): role = 2.0
			if not is_road and role < 0.0:
				continue
			var shape := view.get_child(0).get_child(0).shape as ConcavePolygonShape3D
			var impact_faces := shape.get_faces().size() / 3
			var arrays: Array = view.mesh.surface_get_arrays(0)
			var point_count: int = arrays[Mesh.ARRAY_VERTEX].size()
			if arrays[Mesh.ARRAY_INDEX] != null and not arrays[Mesh.ARRAY_INDEX].is_empty():
				point_count = arrays[Mesh.ARRAY_INDEX].size()
			var render_faces := point_count / 3
			if is_road:
				var expanded := variant.ends_with("_Expanded")
				if not shape.backface_collision or (render_faces <= impact_faces if expanded else render_faces != impact_faces):
					errors.append("Unexpected carriageway collision mesh at " + variant)
				var road_material := view.material_override as ShaderMaterial
				if road_material == null or road_material.shader != Asphalt or road_material.get_shader_parameter("asphalt_albedo") != Aggregate or road_material.get_shader_parameter("asphalt_detail") != AsphaltDetail:
					errors.append("Wrong asphalt scan/material: " + variant)
				else:
					for repair in [["repair_a", 21.4, -1.63], ["repair_b", 37.3, 2.34]]:
						var patch: Vector4 = road_material.get_shader_parameter(repair[0])
						var pos: Vector3 = street.sample_position(repair[1], repair[2], 0.0)
						if Vector2(patch.x, patch.y).distance_to(Vector2(pos.x, pos.z)) > 0.0001 or patch.z <= 0.0 or patch.w <= 0.0:
							errors.append("Unexpected repair placement %s, %s" % [variant, repair[0]])
						repair_centres_checked += 1
				pavement[variant] = [render_faces, impact_faces]
				continue
			checked += 1
			var material := view.material_override as ShaderMaterial
			if material == null or material.shader != Finish or material.get_shader_parameter("concrete_albedo") != Concrete:
				errors.append("Wrong credited concrete finish: " + name_str)
			elif absf(float(material.get_shader_parameter("surface_kind")) - role) > 0.001:
				errors.append("Wrong asphalt/kerb/footway assignment: " + name_str)
			if impact_faces != render_faces or not shape.backface_collision:
				errors.append("Kerb or footway collision was changed: " + name_str)
		street.queue_free()
	if checked != 5 or pavement.size() != 2 or repair_centres_checked != 4:
		errors.append("Missing ground finishes or street variants")
	print("E01_PAVED_FINISH ", JSON.stringify({"surfaces":checked,"repair_centres":repair_centres_checked,"road_visual_and_collision_triangles":pavement,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
