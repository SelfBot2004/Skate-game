extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func arr(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2])
func add_faces(body: StaticBody3D, faces: PackedVector3Array) -> void:
	var node := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	node.shape=shape
	body.add_child(node)
func probe(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x,10,p.z),Vector3(p.x,-5,p.z))
	return root.world_3d.direct_space_state.intersect_ray(q)
func run() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("J08_SHAPE_WITNESS")))
	var data: Array = d.original_witness
	var points: Array[Vector3]=[]
	var old: PackedVector3Array=[]
	for row: Dictionary in data:
		if row.station != 393.: continue
		points.append(arr(row.point))
		if row.du != 0.: continue
		for f: Array in row.faces:
			for v: Array in f: old.append(arr(v))
	var body:=StaticBody3D.new()
	root.add_child(body)
	add_faces(body,old)
	await physics_frame
	var before:Array[Dictionary]=[]
	for p:Vector3 in points: before.append(probe(p))
	# Independent remote continuation has no footprint intersection with the protected six faces.
	var o:=points[1]+Vector3(0,0,3.0)
	add_faces(body,PackedVector3Array([o,o+Vector3(2,0,0),o+Vector3(0,0,2),o+Vector3(2,0,0),o+Vector3(2,0,2),o+Vector3(0,0,2)]))
	await physics_frame
	var same:=0
	for i in points.size():
		var a:=before[i]
		var b:=probe(points[i])
		if not a.is_empty() and a==b and a.shape==0: same+=1
	var added:=probe(o+Vector3(.2,0,.2))
	var new_hit:bool=not added.is_empty() and added.shape==1 and added.collider==body
	var unchanged:bool=body.get_child(0).shape.get_faces()==old
	var ok:bool=same==3 and new_hit and unchanged and old.size()==18
	print("J08_SPLIT_KERNEL "+JSON.stringify({"original_triangles":old.size()/3,"protected_exact":same,"new_same_body_shape_hit":new_hit,"original_array_exact":unchanged,"ok":ok,"scope":"compact six-face native diagnostic; not mounted and no road credit"}))
	quit(int(not ok))
