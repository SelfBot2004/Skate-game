extends SceneTree

const ART := preload("res://examples/breakwater_r74/streets/p75_repair/P75RoadRepairs.tscn")
const DEFAULT := "res://examples/breakwater_r74/BreakwaterR74P75RoadQA.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var packed := load(DEFAULT if args.is_empty() else args[0]) as PackedScene
	if packed == null:
		quit(2)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	var terrain := scene.get_node("R74Terrain")
	var names := ["P75RoadWestCarriageway","P75RoadEastCarriageway"]
	var meshes: Array[MeshInstance3D] = []
	var shape_arrays: Array[PackedVector3Array] = []
	var station_arrays: Array[PackedVector2Array] = []
	var errors := []
	for n in names:
		var mesh := terrain.get_node_or_null(n) as MeshInstance3D
		if mesh == null:
			printerr("Missing exact road shell: "+n)
			quit(2)
			return
		meshes.append(mesh)
		var c := mesh.get_node("Collision").get_child(0) as CollisionShape3D
		shape_arrays.append((c.shape as ConcavePolygonShape3D).get_faces())
		station_arrays.append(mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2])
	var art := scene.get_node_or_null("P75RoadRepairs")
	if art == null:
		art=ART.instantiate()
		scene.add_child(art)
	await physics_frame
	await process_frame
	if art.get("applied") != true or art.get_child_count()!=0:
		errors.append("binding absent or spawned unexpected art body")
	var placements := []
	var checks := 0
	for i in meshes.size():
		var c := meshes[i].get_node("Collision").get_child(0) as CollisionShape3D
		var mat := meshes[i].material_override as ShaderMaterial
		if not shape_arrays[i] == (c.shape as ConcavePolygonShape3D).get_faces():
			errors.append("collision triangles altered")
		if mat == null or mat.get_shader_parameter("paint_verified_dashes") != false:
			errors.append("expected material overlay with paint off")
			continue
		var vr := station_arrays[i]
		var low := INF
		var high := -INF
		var w := 0.
		for uv in vr:
			low=minf(low, uv.x)
			high=maxf(high, uv.x)
			w=maxf(w,absf(uv.y))
		var px := 0
		for k in ["repair_utility_su","repair_edge_su"]:
			var u: Vector2=mat.get_shader_parameter(k)
			var m:=Vector2(1.15,.48) if px==0 else Vector2(.94,.58)
			if u.x-m.x<low+1. or u.x+m.x>high-1. or absf(u.y)+m.y>w-.10:
				errors.append("repair spills toward closure or kerb")
			placements.append({"surface":names[i],"kind":k,"x_m":u.x,"u_m":u.y})
			px+=1
			checks+=1
	print("P75_REPAIRS ",JSON.stringify({"errors":errors,"placements":placements,"repair_checks":checks,"collision_unchanged":not errors.has("collision triangles altered"),"generated_geometry":false}))
	quit(int(not errors.is_empty()))
