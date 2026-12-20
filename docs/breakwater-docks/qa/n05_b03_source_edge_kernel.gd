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
	var variants:Array=[]
	for permutation in [1,2,3]:
		var observed:Array=await hits(make_body(source,cut.changes,permutation),points)
		var center_matches:=0
		var all_same_owner_tolerance:=0
		var different_bilateral:=0
		for i in points.size():
			center_matches+=int(observed[i][1]==original[i][1])
			if observed[i][1].size()==4 and original[i][1].size()==4:
				var ok:=true
				for j in 4:ok=ok and absf(observed[i][1][j]-original[i][1][j])<=.00005
				all_same_owner_tolerance+=int(ok)
			for j in [0,2]:different_bilateral+=int(observed[i][j]!=candidate[i][j])
		variants.append({"permutation":permutation,"exact_center":center_matches,"center_tolerance_count":all_same_owner_tolerance,"different_bilateral_vs_candidate":different_bilateral})
	print("B03_EDGE_KERNEL "+JSON.stringify({"scope":"12 local original faces; reduced fixture not full host","points":points,"baseline":original,"candidate":candidate,"order_controls":variants}))
	quit()
