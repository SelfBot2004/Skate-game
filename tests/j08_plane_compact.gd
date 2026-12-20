extends SceneTree

func _initialize()->void:
	run.call_deferred()

func vector(v:Array)->Vector3:
	return Vector3(v[0],v[1],v[2])

func xyz(v:Vector3)->Array:
	return [v.x,v.y,v.z]

func native(faces:Array, probes:Array)->Dictionary:
	var b:=StaticBody3D.new()
	var c:=CollisionShape3D.new()
	var s:=ConcavePolygonShape3D.new()
	var a:=PackedVector3Array()
	for f:Array in faces:
		for v:Array in f:a.append(vector(v))
	s.set_faces(a)
	c.shape=s
	b.add_child(c)
	root.add_child(b)
	for n in 4:await physics_frame
	var exact:Array=[]
	var mismatch:Array=[]
	for w:Dictionary in probes:
		var p:=vector(w.old[3])
		var h:=root.world_3d.direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(Vector3(p.x,10.,p.z),Vector3(p.x,-5.,p.z),1))
		if h.is_empty():
			mismatch.append({"index":w.index,"missing":true})
		elif h.position==p and h.normal==vector(w.old[4]):
			exact.append(w.index)
		else:
			mismatch.append({"index":w.index,"height_delta_mm":(h.position.y-p.y)*1000.,"normal":xyz(h.normal),"original_normal":w.old[4]})
	b.free()
	for n in 4:await physics_frame
	return {"triangles":faces.size(),"exact":exact,"mismatches":mismatch}

func run()->void:
	var input:=OS.get_environment("J08_COMPACT_PLANES")
	var f:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(input))
	var old:=await native(f.old,f.witnesses)
	var update:=await native(f.new,f.witnesses)
	print("J08_PLANE_COMPACT ",JSON.stringify({"witness_count":f.witnesses.size(),
		"old":old,"candidate":update},"",true,true))
	quit(int(not old.mismatches.is_empty() or not update.mismatches.is_empty()))
