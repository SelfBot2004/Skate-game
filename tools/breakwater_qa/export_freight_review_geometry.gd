extends SceneTree
## Offline evidence from actual generated visual mesh triangles.


func _initialize() -> void:
	run.call_deferred()

func color_for(m: Material, path: String) -> String:
	var key := path.to_lower()
	if key.contains("weatheredstockandreturnpaint"):
		return "c5a55b"
	if m is StandardMaterial3D:
		return m.albedo_color.to_html(false)
	if key.contains("path") or key.contains("pav"):
		return "90999d"
	if key.contains("feather"):
		return "87988e"
	if key.ends_with("/macroformation"):
		return "839183"
	return "848f89"

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [6,7]:
		quit(2)
		return
	var scene_path := args[0]
	var coords := Vector4(float(args[2]),float(args[3]),float(args[4]),float(args[5]))
	var limits := Rect2(Vector2(coords.x,coords.y),Vector2(coords.z-coords.x,coords.w-coords.y))
	if not limits.has_area():
		quit(2)
		return
	var source := load(scene_path) as PackedScene
	if source == null:
		quit(2)
		return
	var scene := source.instantiate() as Node3D
	root.add_child(scene)
	if args.size()==7:
		for step in clampi(int(args[6]),0,16):
			await physics_frame

	await process_frame
	await process_frame
	var output := FileAccess.open(args[1], FileAccess.WRITE)
	if output == null:
		quit(2)
		return
	var nodes := 0
	var faces := 0
	var wrote_textures: Dictionary = {}
	var sources: Dictionary = {}
	var model_box := AABB()
	var has_box := false
	for n in scene.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var box := mi.global_transform * mi.get_aabb()
		if not limits.intersects(Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.001)):
			continue
		var path := str(scene.get_path_to(mi))
		model_box = model_box.merge(box) if has_box else box
		has_box = true
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if arr.size() != Mesh.ARRAY_MAX or not arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				continue
			var vs := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var ix := PackedInt32Array() if arr[Mesh.ARRAY_INDEX] == null else arr[Mesh.ARRAY_INDEX] as PackedInt32Array
			if ix.is_empty():
				for k in vs.size():
					ix.append(k)
			if vs.is_empty() or ix.size() % 3 != 0:
				continue
			var verts: Array = []
			for at in vs:
				var at_world := mi.global_transform*at
				verts.append([at_world.x,at_world.y,at_world.z])
			var data := {"path":path,"rgba":color_for(mi.get_active_material(s),path),"v":verts,"ix":Array(ix)}
			var mat := mi.get_active_material(s)
			if mat is StandardMaterial3D and mat.albedo_texture != null and arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
				var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
				if uv.size() == vs.size():
					var tex_id: int = mat.albedo_texture.get_instance_id()
					if not wrote_textures.has(tex_id):
						var image: Image = mat.albedo_texture.get_image()
						var filename := "freight-base-%d.png" % wrote_textures.size()
						if image != null and not image.is_empty() and (not image.is_compressed() or image.decompress() == OK):
							if image.get_width()>1536 or image.get_height()>1536:
								var scale := 1536.0/maxf(image.get_width(),image.get_height())
								image.resize(maxi(1,roundi(image.get_width()*scale)),maxi(1,roundi(image.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
							if image.save_png(args[1].get_base_dir().path_join(filename)) != OK:
								filename = ""
						else:
							filename = ""
						wrote_textures[tex_id]=filename
					var filename: String = wrote_textures[tex_id]
					if not filename.is_empty():
						data["base_image"] = filename
						data["uv"] = Array(uv).map(func(p: Vector2):return [p.x,1.0-p.y])
			output.store_line(JSON.stringify(data))
			sources[path.get_slice("/",0)]=true
			nodes += 1
			faces += ix.size()/3
	print(JSON.stringify({"scene": scene_path,"surfaces":nodes,"triangles":faces,"site_roots":sources.keys(),"usable_base_albedo_textures":wrote_textures.values().filter(func(a):return not a.is_empty()).size(),"visible_mesh_bounds":[[model_box.position.x,model_box.position.y,model_box.position.z],[model_box.end.x,model_box.end.y,model_box.end.z]]}))
	quit(0 if nodes > 0 else 1)
