extends SceneTree
const H07 := preload("res://examples/breakwater_r74/BreakwaterR74H07QAPreview.tscn")
const Art := preload("res://examples/breakwater_r74/h07_art/h07_context.gd")
const CLEAR := Rect2(-5.5, -3.0, 15.0, 8.0)
const H07_WORLD := Rect2(-212.0, 239.0, 52.0, 70.0)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var bas := H07.instantiate() as Node3D
	var terrain_ref = bas.get_node("R74Terrain")
	terrain_ref.show_h07_yard_finish = false
	root.add_child(bas)
	var old_shape := terrain_ref.get_node("MacroFormationCollision").get_child(0).shape as ConcavePolygonShape3D
	var control := old_shape.get_faces()
	var old_mesh := terrain_ref.get_node("MacroFormation").mesh as ArrayMesh
	var control_visual := old_mesh.surface_get_arrays(0)
	bas.queue_free()
	await physics_frame
	await physics_frame
	var s := H07.instantiate() as Node3D
	root.add_child(s)
	await physics_frame
	await physics_frame
	var terrain: Node3D = s.get_node("R74Terrain")
	var stage: Node3D = s.get_node("T34Site")
	var visual := terrain.get_node("MacroFormation") as MeshInstance3D
	var collider := terrain.get_node("MacroFormationCollision")
	var shape := collider.get_child(0).shape as ConcavePolygonShape3D
	var errors: Array[String] = []
	var probes := 0
	var closest_margin := INF
	if not visual.material_override is ShaderMaterial or visual.material_override.shader != Art.FINISH:
		errors.append("Closed scene context material missing")
	if visual.mesh.surface_get_arrays(0) != control_visual or shape.get_faces() != control:
		errors.append("Macro faces/collider changed")
	var space := s.get_world_3d().direct_space_state
	for mark: Rect2 in [Art.SERVICE, Art.SPUR, Art.COVER]:
		if mark.intersects(CLEAR.grow(1.5)):
			errors.append("Context enters expanded T34 movement reserve")
		closest_margin = minf(closest_margin, CLEAR.position.y - mark.end.y)
		for iz in 7:
			for ix in 7:
				var p := mark.position + mark.size * Vector2(ix / 6.0, iz / 6.0)
				var world := stage.to_global(Vector3(p.x, 0, p.y))
				if not H07_WORLD.has_point(Vector2(world.x,world.z)):
					errors.append("Context outside H07 chart")
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(world + Vector3.UP*7, world - Vector3.UP*7, 1))
				if hit.is_empty() or hit.collider != collider:
					errors.append("Context is not drawn over existing terrain")
				probes += 1
	print(JSON.stringify({"errors":errors,"matched_macro_triangles":shape.get_faces().size()/3,"context_terrain_probes":probes,"minimum_clearance_reserve_m":closest_margin}))
	quit(0 if errors.is_empty() else 1)
