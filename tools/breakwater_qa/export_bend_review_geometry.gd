extends SceneTree
## Offline evidence from actual generated visual mesh triangles.
const SOURCE := "res://examples/breakwater_r74/BreakwaterR74BendQA.tscn"
const LIMITS := Rect2(-253, 133, 75, 69)

func _initialize() -> void:
	run.call_deferred()

func color_for(m: Material, path: String) -> String:
	var key := path.to_lower()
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
	if args.size() != 1:
		quit(2)
		return
	var source := load(SOURCE) as PackedScene
	if source == null:
		quit(2)
		return
	var scene := source.instantiate() as Node3D
	root.add_child(scene)
	if scene.get_node("R74Terrain").get("bend_generated") != true:
		printerr("Held bend was not generated. Refusing image export.")
		quit(2)
		return
	await process_frame
	await process_frame
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		quit(2)
		return
	var nodes := 0
	var faces := 0
	var sources: Dictionary = {}
	for n in scene.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var box := mi.global_transform * mi.get_aabb()
		if not LIMITS.intersects(Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.001)):
			continue
		var path := str(scene.get_path_to(mi))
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
			output.store_line(JSON.stringify({"path":path,"rgba":color_for(mi.get_active_material(s),path),"v":verts,"ix":Array(ix)}))
			sources[path.get_slice("/",0)]=true
			nodes += 1
			faces += ix.size()/3
	print(JSON.stringify({"scene": SOURCE,"surfaces":nodes,"triangles":faces,"site_roots":sources.keys()}))
	quit(0 if nodes > 0 else 1)
