extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func vec(p:Array) -> Vector2:
	return Vector2(p[0],p[1])
func inspect(space: PhysicsDirectSpaceState3D, shape: CapsuleShape3D, a:Vector3, b:Vector3) -> Array:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.transform=Transform3D(Basis.IDENTITY,a)
	q.motion=b-a
	q.collision_mask=1
	var cast:=space.cast_motion(q)
	if cast.size()!=2 or cast[0]>=1.:
		return []
	q.transform.origin=a.lerp(b,minf(cast[1]+.001,1.))
	return space.intersect_shape(q)
func run() -> void:
	var g: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_HOST_REPORT")))
	var plan: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_CAGE_PLAN")))
	var scene := Node3D.new()
	root.add_child(scene)
	for row: Dictionary in g.panels:
		var box_size: Dictionary={}
		for p: Dictionary in plan.panels:
			if p.id==row.id:box_size=p
		assert(not box_size.is_empty())
		var hull: Array=row.footprint_xz
		var a:=vec(hull[0]);var b:=vec(hull[1]);var c:=vec(hull[2]);var d:=vec(hull[3])
		var axis: Vector2=(b-a).normalized()
		var forward:=Vector2(-axis.y,axis.x)
		var centre: Vector2=(a+b+c+d)*.25
		var body:=StaticBody3D.new()
		body.name=row.id
		body.transform=Transform3D(Basis(Vector3(axis.x,0.,axis.y),Vector3.UP,Vector3(-forward.x,0.,-forward.y)),Vector3(centre.x,(box_size.top_y+box_size.bottom_y)*.5,centre.y))
		var col:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(a.distance_to(b),box_size.top_y-box_size.bottom_y,b.distance_to(c))
		col.shape=box
		body.add_child(col)
		scene.add_child(body)
	for i in 3: await physics_frame
	var axis:=vec(plan.axis_origin)
	var v:=vec(plan.forward)
	var cross:=Vector2(-v.y,v.x)
	var request:=CapsuleShape3D.new()
	request.radius=.18
	request.height=1.72
	var records:Array=[]
	for s: float in [14.85,15.75,16.65]:
		for inside: bool in [false,true]:
			var start: float=-7.10 if inside else -7.30
			var u:=start
			var violations:Array=[]
			while u< -1.95001:
				var next:=minf(u+.05,-1.95)
				var pxz:=axis+v*s+cross*u
				var qxz:=axis+v*s+cross*next
				var a:=Vector3(pxz.x,1.915,pxz.y)
				var b:=Vector3(qxz.x,1.915,qxz.y)
				for reverse: bool in [false,true]:
					var hits:=inspect(scene.get_world_3d().direct_space_state,request,b if reverse else a,a if reverse else b)
					for h: Dictionary in hits:
						violations.append({"u":[u,next],"reverse":reverse,"owner":String(h.collider.name)})
				u=next
			records.append({"s":s,"inside_start":inside,"u_start":start,"hits":violations})
	var passed:=true
	for r:Dictionary in records:
		passed=passed and (r.hits.is_empty() if r.inside_start else (r.hits.size()==1 and r.hits[0].owner=="OuterFence" and r.hits[0].reverse))
	print("W402_WIDE_CLEARANCE_CONTROL ",JSON.stringify({"pass":passed,"records":records}))
	quit(int(not passed))
