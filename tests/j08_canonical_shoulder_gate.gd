extends SceneTree

func _initialize()->void:
	run.call_deferred()

func vec(v:Array)->Vector3:
	return Vector3(v[0],v[1],v[2])

func owner(faces:Array,n:String)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=n
	var node:=CollisionShape3D.new()
	var s:=ConcavePolygonShape3D.new()
	var a:=PackedVector3Array()
	for f:Array in faces:
		for v:Array in f:a.append(vec(v))
	s.set_faces(a)
	node.shape=s
	body.add_child(node)
	root.add_child(body)
	return body

func ray(p:Vector3,omit:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,10.,p.z),Vector3(p.x,-5.,p.z),1,omit))

func run()->void:
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("J08_SHOULDER_PLAN")))
	var rotation:=OS.get_environment("J08_MACRO_FACE_ROTATION").to_int()
	var f:Array=d.macro_regraded[49]
	if vec(f[0])!=Vector3(-85.0,.20065660774707794,334.09869384765625) or vec(f[1])!=Vector3(-85.37861633300781,.19493870437145233,331.49176025390625) or vec(f[2])!=Vector3(-85.0,.19373567402362823,331.4367980957031):
		push_error("Original ordinal 33071 replacement subface 0 changed")
		quit(2)
		return
	if rotation in [1,2]:
		d.macro_regraded[49]=[f[rotation],f[(rotation+1)%3],f[(rotation+2)%3]]
	var macro:=owner(d.macro_regraded,"MacroLocal")
	var right:=owner(d.right_regraded_faces,"RightFeatherLocal")
	var b:=owner(d.wedges,"SharedRoadWedges")
	for i in 4:await physics_frame
	var macro_exact:=0
	var wedge_hits:=0
	var max_e:=0.
	var errors:Array=[]
	for w:Dictionary in d.macro_original_witnesses:
		var p:=vec(w.old[3])
		var h:=ray(p)
		if not h.is_empty() and h.collider==macro and h.position==p and h.normal==vec(w.old[4]):
			macro_exact+=1
		else:
			errors.append({"macro_witness":w.index,"owner":str(h.get("collider"))})
	for w:Dictionary in d.wedge_probes:
		var p:=vec(w.xyz)
		var h:=ray(p)
		if not h.is_empty() and h.collider==b:
			wedge_hits+=1
			max_e=maxf(max_e,absf(h.position.y-p.y)*1000.)
		else:
			var wedge_only:=ray(p,[macro.get_rid(),right.get_rid()])
			var macro_only:=ray(p,[right.get_rid(),b.get_rid()])
			errors.append({"wedge":w.wedge,"at":w.xyz,"owner":str(h.get("collider")).get_slice(":",0),
				"wedge_only_y":null if wedge_only.is_empty() else wedge_only.position.y,
				"macro_only_y":null if macro_only.is_empty() else macro_only.position.y})
	print("J08_CANONICAL_WEDGES ",JSON.stringify({"macro_face_rotation":rotation,"macro_exact":macro_exact,"macro_total":d.macro_original_witnesses.size(),
		"wedge_support_hits":wedge_hits,"wedge_total":d.wedge_probes.size(),"max_wedge_error_mm":max_e,
		"regraded_right_faces":d.original_feather_faces_regraded,"regraded_macro_faces":d.original_macro_faces_regraded,
		"road_adjust_mm":d.max_road_vertex_adjust_mm,"errors":errors},"",true,true))
	macro.free();right.free();b.free()
	quit(int(not errors.is_empty() or macro_exact!=42 or wedge_hits!=48))
