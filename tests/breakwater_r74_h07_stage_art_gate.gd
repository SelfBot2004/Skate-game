extends SceneTree
const Step := preload("res://modules/h07_t34/T34StepUp.tscn")
const StageArt := preload("res://examples/breakwater_r74/h07_art/h07_stage_art.gd")

func _initialize() -> void:
	call_deferred("_run")

func _snapshot_shapes(node: Node, state: Dictionary, base: Node) -> void:
	if node is CollisionShape3D:
		var source: Shape3D = node.shape
		var value: Variant = source
		if source is ConcavePolygonShape3D:
			value = source.get_faces()
		elif source is BoxShape3D:
			value = source.size
		state[base.get_path_to(node)] = [node.global_transform, value]
	for child: Node in node.get_children():
		_snapshot_shapes(child, state, base)

func _run() -> void:
	var stage := Node3D.new()
	stage.position = Vector3(-171.0, .565, 261.5)
	stage.rotation_degrees.y = -90.0
	root.add_child(stage)
	var step := Step.instantiate() as Node3D
	stage.add_child(step)
	# Separate render targets simulate the surface nodes owned by the terrain lane.
	var pad := MeshInstance3D.new()
	var feather := MeshInstance3D.new()
	pad.mesh = PlaneMesh.new()
	feather.mesh = PlaneMesh.new()
	root.add_child(pad)
	root.add_child(feather)
	var before: Dictionary = {}
	_snapshot_shapes(step, before, step)
	var launch: MeshInstance3D = step.get_node("T34LaunchVisual")
	var landing: MeshInstance3D = step.get_node("T34LandingVisual")
	var launch_mesh := launch.mesh
	var landing_mesh := landing.mesh
	var children := step.get_child_count()
	StageArt.dress(stage, step, pad, feather)
	var after: Dictionary = {}
	_snapshot_shapes(step, after, step)
	var errors: Array[String] = []
	if before != after or before.size() != 4:
		errors.append("Collision changed")
	if children != step.get_child_count() or launch.mesh != launch_mesh or landing.mesh != landing_mesh:
		errors.append("Visual mesh or hierarchy changed")
	var inputs: Array[MeshInstance3D] = [launch, landing, step.get_node("T34LaunchFace").get_child(1), step.get_node("T34CatchFace").get_child(1), pad, feather]
	var kinds := [0.0, 0.0, 1.0, 1.0, 2.0, 3.0]
	for i in inputs.size():
		var mat := inputs[i].material_override as ShaderMaterial
		if mat == null or mat.shader != StageArt.FINISH or mat.get_shader_parameter("finish_kind") != kinds[i] or mat.get_shader_parameter("scan_albedo") != StageArt.CONCRETE:
			errors.append("Missing or incorrect H07 surface binding %d" % i)
		elif not mat.get_shader_parameter("stage_from_world").is_equal_approx(stage.global_transform.affine_inverse()):
			errors.append("Stage material transform mismatch %d" % i)
	print(JSON.stringify({"errors": errors, "materials": inputs.size(), "unchanged_colliders": before.size()}))
	quit(0 if errors.is_empty() else 1)
