extends SceneTree
## Renderer resource and physical invariance gate; not a rendered visual test.
const BEND = preload("res://examples/breakwater_r74/BreakwaterR74BendQA.tscn")
const PAVING = preload("res://examples/breakwater_r74/streets/bend/K316BendPaving.tres")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)

func _run() -> void:
	var stage := BEND.instantiate()
	root.add_child(stage)
	await physics_frame
	var terrain := stage.get_node("R74Terrain")
	var strip := stage.get_node_or_null("StageK316/BendPavement") as MeshInstance3D
	if strip == null:
		printerr("Missing custom bend pavement")
		quit(1)
		return
	var previous := stage.get_node("StageK316/K316Path") as MeshInstance3D
	check(strip.material_override == PAVING, "custom material not bound")
	check(previous.material_override is StandardMaterial3D, "changed old paved material")
	check(PAVING.shader != null and PAVING.shader.code.contains("shader_type spatial"), "missing shader")
	var old_material := previous.material_override as StandardMaterial3D
	if old_material != null:
		check(old_material.albedo_color.is_equal_approx(PAVING.get_shader_parameter("old_paving")), "visual colour discontinuity at weld")
	for key in [&"aggregate_albedo",&"aggregate_packed"]:
		var texture := PAVING.get_shader_parameter(key) as Texture2D
		check(texture != null and texture.get_size() == Vector2(1024,1024), "missing existing texture %s" % key)
	var collider := strip.get_node("Collision") as StaticBody3D
	var src := (collider.get_child(0) as CollisionShape3D).shape as ConcavePolygonShape3D
	check(src.get_faces() == strip.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "render mesh and collision geometry drift")
	for point: Vector2 in [Vector2(-221.5, 160.15),Vector2(-216.6, 158.72)]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(point.x,2.0,point.y),Vector3(point.x,0.0,point.y),1)
		var result := root.world_3d.direct_space_state.intersect_ray(ray)
		check(result.get("collider") == collider, "intended repair centre does not fall inside the new paving")
	var before := _road_trace(terrain)
	strip.material_override = old_material
	await physics_frame
	var after := _road_trace(terrain)
	check(before == after and before.size() == 61, "material changes physical surface or contact trace")
	check(before.all(func(v: Array) -> bool: return v[0] == collider.get_instance_id()), "surface trace missed the paved body")
	print("K316_BEND_PAVING_FINISH ",JSON.stringify({"checks":checks,"failures":failures,"surface_contacts":before.size()}))
	quit(0 if failures.is_empty() else 1)

func _road_trace(terrain: Node) -> Array:
	var result: Array = []
	for i in range(61):
		var p: Vector3 = terrain.bend_center_at(lerpf(0.15,terrain.bend_length_m-0.15,float(i)/60.0))
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1)
		var hit := root.world_3d.direct_space_state.intersect_ray(ray)
		result.append([hit.collider.get_instance_id(),hit.position.y,hit.normal] if not hit.is_empty() else [-1])
	return result
