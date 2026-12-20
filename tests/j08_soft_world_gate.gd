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
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("J08_SOFT_PLAN")))
	assert(d.soft.size()==46 and d.ambiguous_boundary_y.is_empty() and d.unknown_boundary_y.is_empty())
	var macro:=owner(d.macro,"MacroLocal")
	var locked:=owner(d.locked,"HardRoadLocal")
	var right:=owner(d.right,"RightFeatherLocal")
	var wedge:=owner(d.wedges,"SharedRoadWedges")
	var soft:=owner(d.soft,"SoftOwnerLocal")
	for i in 4:await physics_frame
	var macro_exact:=0
	var hits:=[0,0]
	var totals:=[0,0]
	var errors:Array=[]
	var max_e:=[0.,0.]
	for w:Dictionary in d.macro_witnesses:
		var p:=vec(w.old[3])
		var h:=ray(p)
		if not h.is_empty() and h.collider==macro and h.position==p and h.normal==vec(w.old[4]):
			macro_exact+=1
		else:
			errors.append({"macro_witness":w.index,"owner":str(h.get("collider"))})
	for k in 2:
		var expected:=wedge if k==0 else soft
		var samples:Array=d.right_probes if k==0 else d.soft_probes
		totals[k]=samples.size()
		for w:Dictionary in samples:
			var p:=vec(w.xyz)
			var h:=ray(p)
			if not h.is_empty() and h.collider==expected:
				hits[k]+=1
				max_e[k]=maxf(max_e[k],absf(h.position.y-p.y)*1000.)
			else:
				errors.append({"group":k,"sample":w,"owner":str(h.get("collider")).get_slice(":",0),"y":null if h.is_empty() else h.position.y})
	print("J08_SOFT_NATIVE ",JSON.stringify({"macro_exact":macro_exact,"groups":["right_wedge","new_soft"],"hits":hits,"totals":totals,"max_y_error_mm":max_e,"errors":errors},"",true,true))
	for b in [macro,locked,right,wedge,soft]:b.free()
	quit(int(not errors.is_empty() or macro_exact!=42 or hits!=totals))
