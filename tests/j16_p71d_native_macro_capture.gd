extends SceneTree
## Read-only native MacroFormationCollision source extraction. No proposed mesh.
const ENTRY := "res://examples/breakwater_r74/e04_p71_approach/EastP71RoadApproachQA.tscn"

func _initialize() -> void:
	run.call_deferred()

func xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func run() -> void:
	var b:Variant=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("J16_PREFIX_RING")))
	if not b is Dictionary or b.bounds_xz.size()!=4 or b.plan_ring_xz.size()<4:
		push_error("Missing exact published macro prefix ring")
		quit(2)
		return
	var map:PackedScene=load(ENTRY)
	if map==null:
		quit(2)
		return
	var instance:=map.instantiate()
	print("J16_MACRO_PHASE mount")
	root.add_child(instance)
	for i in 20: await physics_frame
	print("J16_MACRO_PHASE ready")
	var terrain:=instance.get_node("R74Terrain")
	var macro:=terrain.get_node("MacroFormationCollision") as StaticBody3D
	var node:=macro.get_child(0) as CollisionShape3D
	var faces:PackedVector3Array=node.shape.get_faces()
	var out:Array=[]
	# Expand the envelope by a metre; untouched neighboring facets are controls.
	var box:=Rect2(b.bounds_xz[0],b.bounds_xz[1],b.bounds_xz[2]-b.bounds_xz[0],b.bounds_xz[3]-b.bounds_xz[1]).grow(1.)
	for i in range(0,faces.size(),3):
		var a:=node.global_transform*faces[i]
		var c:=node.global_transform*faces[i+1]
		var d:=node.global_transform*faces[i+2]
		var minx:=minf(a.x,minf(c.x,d.x))
		var minz:=minf(a.z,minf(c.z,d.z))
		var maxx:=maxf(a.x,maxf(c.x,d.x))
		var maxz:=maxf(a.z,maxf(c.z,d.z))
		if not Rect2(minx,minz,maxx-minx,maxz-minz).intersects(box,true):continue
		out.append({"id":i/3,"local":[xyz(faces[i]),xyz(faces[i+1]),xyz(faces[i+2])],"world":[xyz(a),xyz(c),xyz(d)]})
	var holds:=instance.get_node("RoadBatchHolds")
	var cap:Dictionary=holds.installed.get("E04P71ApproachStartHold",{})
	var old_cap_valid:bool=holds.closed_ready and not cap.is_empty() and cap.terminal==15.5 and cap.terminal_clearance>=.018
	var border:Array=[]
	if old_cap_valid:
		for v:Vector2 in cap.footprint:border.append([v.x,v.y])
	var report:Dictionary={"scope":"unchanged baseline macro faces near held J16 prefix; no edits",
		"native_macro_path":str(macro.get_path()),"source_shape_total_triangles":faces.size()/3,
		"bounds_plan_xz":b.bounds_xz,"capture_box":[box.position.x,box.position.y,box.end.x,box.end.y],
		"faces":out,"old_cap_valid":old_cap_valid,"old_cap_footprint_xz":border}
	print("J16_NATIVE_MACRO ",JSON.stringify(report,"",true,true))
	quit(int(out.is_empty() or not old_cap_valid))
