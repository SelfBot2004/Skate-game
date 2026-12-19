extends SceneTree
## Export exact baseline geometry of existing cut and closure owners plus
## conservative occupied AABBs of introduced Pass 2–4 prop meshes.
const SCENE := "res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn"
const OWNERS := ["_p75_road_cuts","_e01_east_cuts","_e05_west_cuts","_closed_cuts","_basin_cuts","_e02_cuts","_n02_east_cuts","_closed_road_cuts"]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s: Node3D = load(SCENE).instantiate()
	root.add_child(s)
	for i in 22: await physics_frame
	var t := s.get_node("R74Terrain")
	var cuts := {}
	for owner: String in OWNERS:
		var raw: Variant = t.get(owner)
		if not raw is Array: continue
		for spec: Variant in raw:
			if spec is not Dictionary or not spec.has("verts"): continue
			if not cuts.has(owner): cuts[owner] = []
			var poly := []
			for p: Vector3 in spec.verts: poly.append([p.x,p.z])
			cuts[owner].append(poly)
	var caps := {}
	var props := {}
	for group: Node in s.get_children():
		var records: Variant = group.get("installed")
		if records is Dictionary:
			for spec: Variant in records.values():
				if spec is not Dictionary or not spec.has("footprint"): continue
				var poly := []
				for p: Vector2 in spec.footprint: poly.append([p.x,p.y])
				caps[str(group.name)+":"+str(spec.get("id",caps.size()))] = poly
		if String(group.name).begins_with("Pass"):
			for mesh: MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
				if mesh.mesh == null or not mesh.visible: continue
				var b := mesh.global_transform * mesh.get_aabb()
				if b.size.x<=.0001 or b.size.z<=.0001: continue
				props[str(s.get_path_to(mesh))] = [b.position.x,b.position.z,b.end.x,b.end.z]
	var out := FileAccess.open(OS.get_environment("EAST_BASELINE_NATIVE"),FileAccess.WRITE)
	if out == null:
		push_error("Set EAST_BASELINE_NATIVE to a writable JSON path.")
		quit(1)
		return
	out.store_string(JSON.stringify({"native_cuts":cuts,"caps":caps,"prop_aabb_xz":props}))
	print("EAST_BASELINE ",cuts.size()," road owners, ",caps.size()," caps, ",props.size()," mesh footprints")
	quit(0 if cuts.size()==7 and caps.size()==34 and props.size()>0 else 1)
