extends SceneTree
const View := preload("res://examples/breakwater_r74/BreakwaterR74K316QAPreview.tscn")
const Art := preload("res://examples/breakwater_r74/service_art/k316_service_apron.gd")
const H01 := Rect2(-263,169,24,57)
const WALK := Rect2(-231.75,180.,3.5,36.5)
const HA_2 := Rect2(-230.,214.5,4.,3.)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var baseline := View.instantiate() as Node3D
	var reference = baseline.get_node("R74Terrain")
	reference.show_k316_service_apron = false
	root.add_child(baseline)
	var ground := reference.get_node("MacroFormationCollision").get_child(0).shape as ConcavePolygonShape3D
	var control := ground.get_faces()
	var control_visual: Array = reference.get_node("MacroFormation").mesh.surface_get_arrays(0)
	baseline.queue_free()
	await physics_frame
	await physics_frame
	var s := View.instantiate() as Node3D
	root.add_child(s)
	await physics_frame
	await physics_frame
	var terrain: Node3D = s.get_node("R74Terrain")
	var mesh := terrain.get_node("MacroFormation") as MeshInstance3D
	var collider := terrain.get_node("MacroFormationCollision")
	var shape := collider.get_child(0).shape as ConcavePolygonShape3D
	var errors: Array[String] = []
	if not mesh.material_override is ShaderMaterial or mesh.material_override.get_shader_parameter("k316_concrete") != Art.SCAN:
		errors.append("Missing shared apron texture")
	if mesh.material_override.get_shader_parameter("show_k316_service_apron") != true:
		errors.append("Macro terrain art not bound")
	if mesh.mesh.surface_get_arrays(0) != control_visual or shape.get_faces() != control:
		errors.append("Staged art altered formation geometry or collider")
	if Art.BOUNDS.intersects(H01.grow(1.79)) or Art.BOUNDS.intersects(WALK.grow(1.79)) or Art.BOUNDS.intersects(HA_2.grow(1.79)):
		errors.append("Visual context overlaps screened path, access, or hero reservation")
	var space := s.get_world_3d().direct_space_state
	var probes := 0
	for z in 25:
		for x in 9:
			var p := Art.BOUNDS.position+Art.BOUNDS.size*Vector2(x/8.,z/24.)
			var at := Vector3(p.x,0.,p.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*7.,at-Vector3.UP*7.,1))
			if hit.is_empty() or hit.collider != collider:
				errors.append("Staged art footprint falls on non-macro or missing ground: "+str(p))
			probes += 1
	print(JSON.stringify({"errors":errors,"rays":probes,"identical_macro_collision_triangles":control.size()/3,"min_path_clearance":WALK.position.x-Art.BOUNDS.end.x,"min_hero_clearance":Art.BOUNDS.position.x-H01.end.x}))
	quit(0 if errors.is_empty() else 1)
