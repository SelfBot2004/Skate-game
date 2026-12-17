extends Node3D
## Distinct Breakwater Docks structures only. Blueprint X east and Z north
## become local Godot X and -Z exactly once. Neither roads nor stunts modified.
const IDS := ["S04", "S17", "S18", "S20"]
const BELOW_ROOF := 0.035
var _mats: Dictionary = {}
var _anchor_report: Dictionary = {}
var _visuals: Dictionary = {}

func build(plan: Dictionary, collision_layer: int = 1) -> Dictionary:
	if not _anchor_report.is_empty():
		return _anchor_report.duplicate(true)
	for raw in plan.get("features", []):
		var id := String(raw.get("id", ""))
		if id not in IDS or _anchor_report.has(id):
			continue
		var limits := _footprint(raw.get("footprint_xz", []))
		if limits.size.x < 2.0 or limits.size.y < 2.0:
			continue
		var center := limits.get_center()
		var size := limits.size
		var base := 0.0 if id == "S04" else float(raw.get("base", 0))
		var top := float(raw.get("top", 0))
		var landmark := Node3D.new()
		landmark.name = id + "_" + String(raw.get("name", "Landmark")).replace(" ", "_")
		add_child(landmark)
		landmark.position = Vector3(center.x, base, center.y)
		_visuals = {}
		var height := 0.7 if id == "S20" else top - base
		if height <= 0.0:
			landmark.queue_free()
			continue
		match id:
			"S20":
				_box("concrete",Vector3(0,height*.5,0),Vector3(size.x-.012,height,size.y-.012))
				var detail:=preload("res://scripts/bd04_crane_mesh.gd").new()
				detail.name="ElectricLatticeCrane"
				landmark.add_child(detail)
				detail.build()
		var visual_batches := 0
		if id == "S20":
			_flush_visuals(landmark)
			visual_batches = _visuals.size()
		else:
			visual_batches = preload("res://scripts/bd04_facade_mesh.gd").new().build(landmark,id,size,height)
		var solid := StaticBody3D.new()
		solid.name = "FootprintCollision"
		solid.collision_layer = collision_layer
		solid.collision_mask = 0
		landmark.add_child(solid)
		var box := BoxShape3D.new()
		box.size = Vector3(size.x, height, size.y)
		var shape := CollisionShape3D.new()
		shape.shape = box
		solid.add_child(shape)
		shape.position.y = height * 0.5
		_anchor_report[id] = {
			"godot_xz": limits, "base_m": base, "top_m": base + height,
			"roof_skateable": id == "S04", "solid_shapes": 1,
			"material_batches": visual_batches,
		}
	return _anchor_report.duplicate(true)

func _footprint(vertices: Array) -> Rect2:
	if vertices.size() < 4:
		return Rect2()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for point in vertices:
		if not point is Array or point.size() < 2:
			return Rect2()
		var xz := Vector2(float(point[0]), -float(point[1]))
		if not xz.is_finite():
			return Rect2()
		lo = lo.min(xz)
		hi = hi.max(xz)
	# Rev D building footprints are rectangles. Re-audit before laying new
	# rotated/concave revisions with a collision box, rather than overfilling.
	for point in vertices:
		var xz := Vector2(float(point[0]), -float(point[1]))
		if minf(absf(xz.x - lo.x), absf(xz.x - hi.x)) > 0.002 or minf(absf(xz.y - lo.y), absf(xz.y - hi.y)) > 0.002:
			return Rect2()
	return Rect2(lo, hi - lo)

func _beam(key: String, start: Vector3, finish: Vector3, width: float) -> void:
	var d := finish - start
	var u := d.normalized()
	var x := u.cross(Vector3.BACK).normalized()
	if x.length_squared() < 0.01:
		x = u.cross(Vector3.RIGHT).normalized()
	var z := x.cross(u).normalized()
	_box(key, (start + finish) * 0.5, Vector3(width, d.length(), width), Basis(x,u,z))

func _box(key: String, position_local: Vector3, size: Vector3, orientation := Basis.IDENTITY) -> void:
	if not _visuals.has(key):
		_visuals[key] = []
	_visuals[key].append(Transform3D(orientation.scaled_local(size), position_local))

func _flush_visuals(landmark: Node3D) -> void:
	for key in _visuals.keys():
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		box.material = _material(key)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = box
		var instances: Array = _visuals[key]
		batch.instance_count = instances.size()
		for i in range(instances.size()):
			batch.set_instance_transform(i, instances[i])
		var mesh_instance := MultiMeshInstance3D.new()
		mesh_instance.name = "Batch_" + key
		mesh_instance.multimesh = batch
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		landmark.add_child(mesh_instance)

func _material(key: String) -> StandardMaterial3D:
	if not _mats.has(key):
		const COLORS := {
			"brick": "74534b", "clad": "647272", "blue": "37494e",
			"dark": "2e393b", "roof": "6d6e69", "glass": "4c626e",
			"steel": "84908b", "concrete": "8b8474", "gantry": "a47c4f",
		}
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(COLORS.get(key, "776857"))
		mat.roughness = 0.82
		_mats[key] = mat
	return _mats[key]
