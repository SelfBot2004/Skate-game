extends SceneTree
func _initialize() -> void: run.call_deferred()
func data(p:String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://"+p+".json"))
func vec(p:Array)->Vector3: return Vector3(p[0],p[1],p[2])
func vals(p:Vector3)->Array: return [p.x,p.y,p.z]
func signed_query(at:Array, ids:Array) -> Dictionary:
	var p:=Vector3(at[0],1.115,at[1])
	var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*5.,p-Vector3.UP*3.,1)
	q.hit_back_faces=false
	var hit:=root.world_3d.direct_space_state.intersect_ray(q)
	if hit.is_empty():return {}
	return {"source_face":ids[hit.face_index],"position":vals(hit.position),"normal":vals(hit.normal)}

func run()->void:
	var src:=data("w404-native-join-source")
	var candidate:=data("candidate")
	var rejects:=data("w404-full-miter-collision-rejected")
	var query:Array=[]
	for p:Dictionary in rejects.exterior_deltas:query.append(p.at_xz)
	var body:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	body.add_child(cs)
	root.add_child(body)
	var out:Dictionary={}
	for key:String in ["source","reconstructed","cut","bare_forward","bare_reverse"]:
		var flat:=PackedVector3Array()
		var ids:Array=[]
		match key:
			"source","reconstructed":
				for row:Array in src.local_macro_faces.faces_world_xyz:
					ids.append(row[0])
					for p:Array in row.slice(1):flat.append(vec(p))
			"cut":
				for row:Array in candidate.retained_macro_nearby:
					ids.append(row[0])
					for p:Array in row[1]:flat.append(vec(p))
			_:
				for n:int in ([14950,14951] if key=="bare_forward" else [14951,14950]):
					for row:Array in src.local_macro_faces.faces_world_xyz:
						if int(row[0])==n:
							ids.append(n)
							for p:Array in row.slice(1):flat.append(vec(p))
		var shape:=ConcavePolygonShape3D.new()
		shape.set_faces(flat)
		cs.shape=shape
		for i in 3:await physics_frame
		var arr:Array=[]
		for at:Array in query:arr.append({"at_xz":at,"hit":signed_query(at,ids)})
		out[key]=arr
	print("W404_COMPACT_STRICT "+JSON.stringify(out))
	quit()
