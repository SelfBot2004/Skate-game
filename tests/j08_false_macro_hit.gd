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
	var p:=Vector3(-85.04582977294922,.1938813179731369,331.4434509277344)
	var hits:Array=[]
	for i in d.macro_regraded.size():
		var f:Array=d.macro_regraded[i]
		var b:=owner([f],"Single")
		for t in 2:await physics_frame
		var h:=ray(p)
		if not h.is_empty():hits.append({"face_index":i,"face":f,"height":h.position.y,"normal":[h.normal.x,h.normal.y,h.normal.z]})
		b.free()
		for t in 2:await physics_frame
	print("J08_FALSE_MACRO_HIT ",JSON.stringify({"point":[p.x,p.y,p.z],"hits":hits},"",true,true))
	quit()
