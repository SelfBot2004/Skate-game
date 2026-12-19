extends SceneTree

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)

func _snapshot(n: Node, out: Array) -> void:
	for c: Node in n.get_children():
		if c is CollisionShape3D or c is Marker3D or c.name == &"RoofEnvelope":
			var signature: Variant = (c.shape as BoxShape3D).size if c is CollisionShape3D else (c.get_aabb() if c is MeshInstance3D else Vector3.ZERO)
			out.append([n.name,c.global_transform,signature])
		_snapshot(c,out)

func _vec(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func _export(n: Node, origin: Vector3, out: Array) -> void:
	if n is MeshInstance3D and n.visible:
		for s in range(n.mesh.get_surface_count()):
			var m: StandardMaterial3D = n.material_override if n.material_override else n.mesh.surface_get_material(s)
			var arr: Array = n.mesh.surface_get_arrays(s)
			var vs: Array = []
			for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
				vs.append(_vec(n.to_global(v)-origin))
			var colors: Array = []
			if arr[Mesh.ARRAY_COLOR] != null:
				for c: Color in arr[Mesh.ARRAY_COLOR]:
					colors.append(_vec(Vector3(c.r,c.g,c.b)))
			var uvs: Array = []
			if arr[Mesh.ARRAY_TEX_UV] != null:
				for uv: Vector2 in arr[Mesh.ARRAY_TEX_UV]:
					uvs.append([uv.x,uv.y])
			var color: Color = m.albedo_color if m else Color.WHITE
			out.append({"vs":vs,"indices":Array(arr[Mesh.ARRAY_INDEX]) if arr[Mesh.ARRAY_INDEX] != null else [],"color":_vec(Vector3(color.r,color.g,color.b)),"colors":colors,"uvs":uvs,"brick":m != null and m.albedo_texture != null,"roughness":m.roughness if m else .7,"metallic":m.metallic if m else 0.0})
	for c: Node in n.get_children():
		_export(c,origin,out)

func _run() -> void:
	var scene := preload("res://examples/breakwater_r74/architecture/Architecture.tscn")
	var finished: Node3D = scene.instantiate()
	var original: Node3D = scene.instantiate()
	original.finish_staff_and_rail_facades = false
	root.add_child(original)
	root.add_child(finished)
	var export_data := {}
	var atlas: Texture2D = null
	var surfaces := 0
	for ref: Node3D in original.get_children():
		var after: Node3D = finished.get_node(String(ref.name))
		var before_snapshot: Array = []
		var after_snapshot: Array = []
		_snapshot(ref,before_snapshot)
		_snapshot(after,after_snapshot)
		_check(var_to_str(before_snapshot) == var_to_str(after_snapshot), String(ref.name)+" identical physics/threshold/roof envelope")
		var changed := String(ref.name) in ["B03","B25"]
		_check((after.find_child("FinishedFacade",true,false) != null) == changed, String(ref.name)+" scope check")
		if not changed:
			continue
		for face: String in ["north","south","east","west"]:
			var wall: Node3D = after.get_node(face)
			var finish: MeshInstance3D = wall.get_node("FinishedFacade")
			var ab := finish.get_aabb()
			_check(ab.end.z <= 0.0 and ab.position.y >= 0.0, "%s/%s no exterior or below-floor protrusion" %[ref.name,face])
			var textured := 0
			for i in range(finish.mesh.get_surface_count()):
				surfaces += 1
				var mat: StandardMaterial3D = finish.mesh.surface_get_material(i)
				var array: Array = finish.mesh.surface_get_arrays(i)
				var normals: PackedVector3Array = array[Mesh.ARRAY_NORMAL]
				_check(not normals.is_empty() and normals[0].z > .01, "%s/%s outward first normal" %[ref.name,face])
				if mat.albedo_texture:
					textured += 1
					_check(mat.albedo_texture.get_size() == Vector2(512,512), "credited atlas dimensions")
					if atlas == null:
						atlas = mat.albedo_texture
					_check(atlas == mat.albedo_texture, "one shared texture instance")
					var uvs: PackedVector2Array = array[Mesh.ARRAY_TEX_UV]
					_check(uvs.size() == normals.size() and uvs[0] != uvs[1], "real fitted face UVs")
			_check(textured == 1, "%s/%s textured masonry" %[ref.name,face])
		var geometry: Array = []
		_export(after,after.global_position,geometry)
		export_data[String(ref.name)] = geometry
	var f := FileAccess.open("user://facade_render_geometry.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(export_data))
	f.close()
	print(JSON.stringify({"checks":checks,"facade_surfaces":surfaces,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
