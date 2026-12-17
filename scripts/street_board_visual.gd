extends Node3D
## Render-only Tevy skateboard. The rider's deck origin, contact queries,
## collider, and art selection are not owned by this scene.
const SOURCE := preload("res://models/board/tevy_street.glb")
const UNDERSIDE_CENTER_Y := 0.020
const WHEEL_RADIUS_M := 0.0265
const STOCK := Color("2d4e69")
static var _projection_cache: Dictionary = {}
var _faces: Array[MeshInstance3D] = []
var _wheels: Array[MeshInstance3D] = []
var _wheel_rest: Array[Quaternion] = []
var _wheel_angles := PackedFloat32Array()
var _wheel_centers := PackedVector3Array()
var _wheel_sample_ready := false
var _trucks: Array[MeshInstance3D] = []
var _stock_textures: Array[Material] = []
var _art_meshes: Array[Mesh] = []
var _art_materials: Array[StandardMaterial3D] = []

func configure() -> bool:
	var model := SOURCE.instantiate()
	add_child(model)
	for face_name: String in ["DeckTop", "DeckBottom", "DeckEdge"]:
		var face := model.find_child(face_name, true, false) as MeshInstance3D
		if face == null or face.mesh == null:
			return false
		_faces.append(face)
		_stock_textures.append(face.mesh.surface_get_material(0))
	for axle: String in ["F", "R"]:
		var hanger := model.find_child("skateboard_truck_" + axle + "_mesh", true, false) as MeshInstance3D
		if hanger == null:
			return false
		_trucks.append(hanger)
		for side: String in ["L", "R"]:
			var wheel := model.find_child("skateboard_wheel_" + axle + side + "_mesh", true, false) as MeshInstance3D
			if wheel == null:
				return false
			_wheels.append(wheel)
			_wheel_rest.append(wheel.quaternion)
			_wheel_angles.append(0.0)
			_wheel_centers.append(Vector3.ZERO)
	for i in 2:
		if not _projection_cache.has(i):
			var arrays := _faces[i].mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uv := PackedVector2Array()
			uv.resize(points.size())
			for p in points.size():
				uv[p] = Vector2(0.5 + points[p].x / 0.28 * (1.0 if i == 0 else -1.0), 0.5 + points[p].z / 0.85)
			arrays[Mesh.ARRAY_TEX_UV] = uv
			# Imported tangents are for the atlas, not the artwork UVs.
			arrays[Mesh.ARRAY_TANGENT] = null
			var projected := ArrayMesh.new()
			projected.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			_projection_cache[i] = projected
		_art_meshes.append(_projection_cache[i])
		var material := StandardMaterial3D.new()
		material.roughness = 0.88 if i == 0 else 0.65
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_art_materials.append(material)
	return true

func paint(color: Color) -> void:
	for i in 2:
		# Restore the imported atlas on both shaped faces, then release art refs.
		if _faces[i].mesh == _art_meshes[i]:
			_faces[i].mesh = _projection_cache[2 + i]
		_faces[i].material_override = null
		_art_materials[i].albedo_texture = null
	if color != STOCK:
		_faces[1].material_override = _tint(_stock_textures[1], color)

func art(top: Texture2D, bottom: Texture2D) -> void:
	for i in 2:
		if not _projection_cache.has(2 + i):
			_projection_cache[2 + i] = _faces[i].mesh
		_faces[i].mesh = _art_meshes[i]
		_art_materials[i].albedo_texture = top if i == 0 else bottom
		_faces[i].material_override = _art_materials[i]

# Wind the visible tyres on the authored axle only. Axles, nuts and mount
# meshes keep their original transforms, and the rider never reads the phase.
func advance_wheels(contact_mask: int, displacement: Vector3, max_step: float) -> void:
	if contact_mask == 0 or not displacement.is_finite() or displacement.length_squared() > max_step * max_step:
		_wheel_sample_ready = false
		return
	var moving := displacement.length_squared() > 0.00000004
	var up := global_basis.y.normalized()
	for i in _wheels.size():
		var wheel := _wheels[i]
		var center := wheel.global_position
		var travel := center - _wheel_centers[i]
		_wheel_centers[i] = center
		if not _wheel_sample_ready or not moving or (contact_mask & (1 << i)) == 0 or not travel.is_finite() or travel.length_squared() > max_step * max_step:
			continue
		var rolling_direction := wheel.global_basis.x.normalized().cross(up).normalized()
		var distance := travel.dot(rolling_direction)
		if absf(distance) < 0.00002:
			continue
		_wheel_angles[i] = fposmod(_wheel_angles[i] + distance / WHEEL_RADIUS_M, TAU)
		_spin_tyre(i)
	_wheel_sample_ready = true

func _spin_tyre(i: int) -> void:
	_wheels[i].quaternion = _wheel_rest[i] * Quaternion(Vector3.RIGHT, _wheel_angles[i])

func wheel_pose() -> PackedFloat32Array:
	return _wheel_angles.duplicate()

func restore_wheel_pose(phases: PackedFloat32Array) -> void:
	if phases.size() == _wheels.size():
		for i in _wheels.size():
			_wheel_angles[i] = phases[i]
			_spin_tyre(i)
	_wheel_sample_ready = false

func reset_wheels() -> void:
	for i in _wheels.size():
		_wheel_angles[i] = 0.0
		_spin_tyre(i)
	_wheel_sample_ready = false

func hardware(index: int, wheel: Color, truck: Color) -> void:
	for part: MeshInstance3D in _wheels:
		part.material_override = _tint(part.mesh.surface_get_material(0), wheel) if index != 0 else null
	for part: MeshInstance3D in _trucks:
		part.material_override = _tint(part.mesh.surface_get_material(0), truck) if index != 0 else null

func _tint(base: Material, color: Color) -> StandardMaterial3D:
	var material := base.duplicate() as StandardMaterial3D if base is StandardMaterial3D else StandardMaterial3D.new()
	material.albedo_color = color
	return material
