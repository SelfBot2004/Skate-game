extends SceneTree
var space:PhysicsDirectSpaceState3D
var checks:=0
var bad:Array[String]=[]
var worst_seam:=0.0
var worst_grade:=0.0
func _initialize() -> void:
	call_deferred("_run")
func _check(ok:bool,msg:String) -> void:
	checks+=1
	if not ok: bad.append(msg)
func _hit(p:Vector2,mask:int) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,5.,p.y),Vector3(p.x,-3.,p.y),mask))
func _setlayer(n:Node,layer:int) -> void:
	if n is StaticBody3D:
		n.collision_layer=1
		if n.has_meta("probe_layer"):
			n.collision_layer=int(n.get_meta("probe_layer"))
		else:
			n.collision_layer=layer
	for c:Node in n.get_children():_setlayer(c,layer)
func _sig(n:Node,out:Array) -> void:
	if n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
		out.append(hash(n.shape.get_faces()))
	for c:Node in n.get_children():_sig(c,out)
func _run() -> void:
	var current := preload("res://examples/breakwater_r74/w6_native/W6NativeClosed.tscn").instantiate()
	root.add_child(current)
	var s := current.get_node("Street")
	var t := current.get_node("Terrain")
	_check(t.tie_generated,"Missing coordinated terrain cut")
	if not t.tie_generated:
		print(JSON.stringify({"checks":checks,"errors":bad}))
		quit(1)
		return
	_setlayer(s,2)
	_setlayer(t,1)
	_setlayer(t.get_node("StreetUnionFeatherCollision"),16)
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://examples/breakwater_r74/w6_native/e01-w6-candidate.json"))
	for i in range(4): await physics_frame
	space=root.world_3d.direct_space_state
	for item:Array in [[d.w6_tris,4],[d.band_tris,8]]:
		for k in range(0,item[0].size(),3):
			var a:Array=item[0][k]
			var b:Array=item[0][k+1]
			var c:Array=item[0][k+2]
			var p:=Vector2((a[0]+b[0]+c[0])/3.,(a[2]+b[2]+c[2])/3.)
			var mask:int=item[1]
			var h:=_hit(p,mask)
			_check(not h.is_empty() and _hit(p,31^mask).is_empty(),"Candidate centre unsupported/overlap "+str(p)+" expected "+str(mask)+" details "+str([_hit(p,1),_hit(p,2),_hit(p,4),_hit(p,8),_hit(p,16)].map(func(hit):return hit.get("position"))))
	var at:=Vector2(-131.656707763672,-41.8447074890137)
	for ix in range(-64,65):
		var p:=at+Vector2(ix*.000005,0.)
		print(JSON.stringify({"sample_um":ix*5,"p":[p.x,p.y],"hits":[not _hit(p,1).is_empty(),not _hit(p,4).is_empty(),not _hit(p,16).is_empty()]}))
	quit()
	return
