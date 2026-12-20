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

func make_split(rows:Array, cut:Array, mode:int)->StaticBody3D:
	var body:=StaticBody3D.new()
	var immutable:=PackedVector3Array()
	var clipped:=PackedVector3Array()
	var changes:Dictionary={}
	for row:Dictionary in cut:
		changes[int(row.face_index)]=row.new_faces
	for row:Dictionary in rows:
		var changed:=changes.has(int(row.face_index))
		var faces:=PackedVector3Array()
		for face:Array in changes.get(int(row.face_index),[row.vertices]):
			for p:Array in face:
				faces.append(Vector3(p[0],p[1],p[2]))
		if mode==2:
			add_faces(body,faces)
		elif changed:
			clipped.append_array(faces)
		else:
			immutable.append_array(faces)
	if mode==0:
		add_faces(body,immutable)
		add_faces(body,clipped)
	elif mode==1:
		add_faces(body,clipped)
		add_faces(body,immutable)
	return body

func add_faces(body:StaticBody3D, faces:PackedVector3Array)->void:
	if faces.is_empty():
		return
	var concave:=ConcavePolygonShape3D.new()
	concave.set_faces(faces)
	var shape:=CollisionShape3D.new()
	shape.shape=concave
	body.add_child(shape)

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
	if args.size()!=3 or Engine.get_version_info().hash!="6b1d9928daae3867beddb1110a99468b4b09cf34":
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
	for mode in [0,1,2]:
		var observed:Array=await hits(make_split(source,cut.changes,mode),points)
		var center_matches:=0
		var bilateral_changes:=0
		var center_cases:Array=[]
		for i in points.size():
			var baseline:Array=original[i][1]
			var center:Array=observed[i][1]
			center_matches+=int(center==baseline)
			for j in [0,2]:
				bilateral_changes+=int(observed[i][j]!=candidate[i][j])
			center_cases.append({"center":center,"y_delta_m":center[0]-baseline[0] if center.size()==4 else null,
				"normal_exact":center.slice(1)==baseline.slice(1) if center.size()==4 else false})
		variants.append({"mode":mode,"exact_center":center_matches,"bilateral_changes":bilateral_changes,"center_cases":center_cases})
	print("B03_IMMUTABLE_EDGE "+JSON.stringify({"scope":"12 local original faces; reduced fixture not full host","points":points,"baseline":original,"candidate":candidate,"variants":variants}))
	quit()
