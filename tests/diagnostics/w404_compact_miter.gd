extends SceneTree
var failures: Array=[]
var checks:=0
func _initialize() -> void: run.call_deferred()
func v(p: Array) -> Vector3:return Vector3(p[0],p[1],p[2])
func faces(name_: String, data: Array) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=name_
	body.collision_mask=0
	var shape:=ConcavePolygonShape3D.new()
	var flat:=PackedVector3Array()
	for tri: Array in data:
		for p: Array in tri:flat.append(v(p))
	shape.set_faces(flat)
	var cs:=CollisionShape3D.new()
	cs.shape=shape
	body.add_child(cs)
	root.add_child(body)
	return body
func ray(p: Vector3,a:=.20,b:=-.22,skip:Array[RID]=[]) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*a,p+Vector3.UP*b,1,skip)
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)
func check(ok: bool,why: Variant) -> void:
	checks+=1
	if not ok:failures.append(why)

func run() -> void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://candidate.json"))
	for key: String in data.faces:faces(key,data.faces[key])
	for key: String in data.retained_terminal_faces:faces(key,data.retained_terminal_faces[key])
	var remainder: Array=[]
	for item: Array in data.retained_macro_nearby:remainder.append(item[1])
	faces("OriginalMacroWithScopedCut",remainder)
	# Geometric copies of the actual four original hold footprints. Original working
	# preview is never mounted or modified. World axes are exact on these two arms.
	for i in data.old_caps.size():
		var cap:Dictionary=data.old_caps[i]
		var body:=StaticBody3D.new()
		body.name="RetainedCap"+str(i)
		var sh:=BoxShape3D.new()
		var bb:=Rect2(Vector2(cap.footprint_xz[0][0],cap.footprint_xz[0][1]),Vector2.ZERO)
		for pp: Array in cap.footprint_xz:bb=bb.expand(Vector2(pp[0],pp[1]))
		sh.size=Vector3(bb.size.x,1.30,bb.size.y)
		body.position=Vector3(bb.get_center().x,cap.bottom+.65,bb.get_center().y)
		var cs:=CollisionShape3D.new()
		cs.shape=sh
		body.add_child(cs)
		root.add_child(body)
	for i in 5:await physics_frame
	for arm: int in [0,1]:
		for j in range(1,130):
			var s:float=float(j)/130
			for u:float in [-1.20,-.90,-.60,-.20,0.,.20,.60,.90,1.20]:
				var p:Vector3=Vector3(lerpf(-436.75,-439.-u,s),1.115,90.-u) if arm==0 else Vector3(-439.-u,1.115,lerpf(90.-u,96.,s))
				var hit:=ray(p)
				check(not hit.is_empty() and hit.collider.name=="new_deck",["deck",arm,j,u])
				if not hit.is_empty():
					check(ray(p,.20,-.22,[hit.rid]).is_empty(),["no stacked support",arm,j,u])
	for idx: int in [0,1]:
		for u:float in [-1.20,-.9,-.4,0.,.4,.9,1.2]:
			for d:float in [-.016,.016]:
				var p:=Vector3(-436.75+d,1.114,90.-u) if idx==0 else Vector3(-439.-u,1.116,96.+d)
				var hit:=ray(p)
				check(not hit.is_empty() and absf(hit.position.y-(1.1121 if idx==0 else 1.116)+.012*u)<.003,["pinned seam",idx,d,u])
	for i in data.old_caps.size():
		var cap: Dictionary=data.old_caps[i]
		var c:=Vector3(cap.position_xz[0],cap.bottom+.60,cap.position_xz[1])
		var across:=Vector3(cap.axis_xz[0],0,cap.axis_xz[1])
		var along:=Vector3(across.z,0,-across.x)
		for u:float in [-1.35,-.9,-.4,0.,.4,.9,1.35]:
			for dir:float in [-1.,1.]:
				var p:=c+across*u
				var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+along*.4*dir,p-along*.4*dir,1))
				check(not hit.is_empty() and hit.collider.name=="RetainedCap"+str(i),["guard",i,u,dir])
	print("W404_COMPACT_MITER "+JSON.stringify({"checks":checks,"failures":failures.size(),"samples":failures.slice(0,20),"scope":"local original terminal faces + proposed miter + isolated clipped macro + four retained panel proxies; no rider, full host or credit"}))
	quit(int(not failures.is_empty()))
