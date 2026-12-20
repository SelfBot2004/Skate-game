extends SceneTree

func _initialize()->void:
	call_deferred("run")

func payload(path:String)->Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func make_body(rows:Array, cut:Array, variant:int=0)->StaticBody3D:
	var body:=StaticBody3D.new()
	var faces:=PackedVector3Array()
	var changes:Dictionary={}
	for row:Dictionary in cut:changes[int(row.face_index)]=row.new_faces
	var ordered:=rows.duplicate()
	if variant & 2:ordered.reverse()
	for row:Dictionary in ordered:
		var triangles:Array=changes.get(int(row.face_index),[row.vertices]).duplicate()
		if variant & 1:triangles.reverse()
		for face:Array in triangles:
			for p:Array in face: faces.append(Vector3(p[0],p[1],p[2]))
	var concave:=ConcavePolygonShape3D.new()
	concave.set_faces(faces)
	var shape:=CollisionShape3D.new()
	shape.shape=concave
	body.add_child(shape)
	return body

func hits(body:StaticBody3D, points:Array)->Array:
	root.add_child(body)
	for i in 2:await physics_frame
	var out:Array=[]
	var world:=root.get_world_3d().direct_space_state
	for p:Array in points:
		var row:Array=[]
		for shift:float in [-.002,0.,.002]:
			var h:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p[0]+shift,12.,p[1]),Vector3(p[0]+shift,-8.,p[1])))
			if h.is_empty():row.append([])
			else:row.append([h.position.y,h.normal.x,h.normal.y,h.normal.z])
		out.append(row)
	body.free()
	await physics_frame
	return out

func serialized_equal(saved:Array, live:Array)->bool:
	if saved.size()!=live.size():
		return false
	for i in saved.size():
		if saved[i].size()!=live[i].size():
			return false
		for j in saved[i].size():
			if saved[i][j].size()!=live[i][j].size():
				return false
			for k in saved[i][j].size():
				if absf(saved[i][j][k]-live[i][j][k])>1e-12:
					return false
	return true

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or Engine.get_version_info().hash!="6b1d9928daae3867beddb1110a99468b4b09cf34":
		quit(2)
		return
	var source:Array=payload(args[0])
	var cut:Dictionary=payload(args[1])
	var report:Dictionary=payload(args[2])
	var points:Array=[]
	for w:Array in report.exterior_errors+report.witness_errors:points.append(w[0])
	var original:Array=await hits(make_body(source,[]),points)
	var candidate:Array=await hits(make_body(source,cut.changes),points)
	var canonical:Dictionary=payload(args[0].get_base_dir()+"/n05-b03-source-edge-kernel.json")
	if not serialized_equal(canonical.baseline,original) or not serialized_equal(canonical.candidate,candidate) or points.size()!=11:
		push_error("Original and clipped compact controls must match published native evidence")
		quit(1)
		return
	var variants:Array=[]
	for record:Dictionary in payload(args[3]):
		var observed:Array=await hits(make_body(source,record.changes),points)
		var exact_centres:Array=[]
		var exact_normals:Array=[]
		var exact_heights:Array=[]
		var bilateral_changes:=0
		for i in points.size():
			var baseline:Array=original[i][1]
			var center:Array=observed[i][1]
			if center==baseline:
				exact_centres.append(i)
			if center.size()==4 and baseline.size()==4:
				if center.slice(1)==baseline.slice(1):
					exact_normals.append(i)
				if center[0]==baseline[0]:
					exact_heights.append(i)
			for j in [0,2]:
				bilateral_changes+=int(observed[i][j]!=candidate[i][j])
		variants.append({"mode":record.mode,"affected_vertex_entries":record.affected_vertex_entries,
			"max_y_delta_m":record.max_y_delta_m,"exact_centres":exact_centres,"exact_normals":exact_normals,
			"exact_heights":exact_heights,"bilateral_changes":bilateral_changes,
			"named_centres":[observed[9][1],observed[10][1]]})
	print("B03_SOURCE_PRECISION "+JSON.stringify({"scope":"12 local source faces; same binary32 XZ; not full host",
		"points":points,"baseline":original,"candidate":candidate,"variants":variants}))
	quit()
