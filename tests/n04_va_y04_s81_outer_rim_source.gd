extends "res://tests/n04_va_y04_s81_coupon_gate.gd"
## Read-only ray and source-edge export. No candidate collision is mounted.
const REVIEW := "res://docs/breakwater-docks/qa/n04-va-y04-s81-feather-surface.json"

func xz(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)

func source_hits(space:PhysicsDirectSpaceState3D,p:Vector2)->Array:
	var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,.90,p.y),Vector3(p.x,-.50,p.y),1))
	if h.is_empty():return []
	var q:Vector3=h.position
	var n:Vector3=h.normal
	return [str(h.collider.get_path()).trim_prefix("/root/N04VAY04HeldS81CouponQA/"),[q.x,q.y,q.z],[n.x,n.y,n.z],h.shape]

func run()->void:
	var scene:=MAP.instantiate() as Node3D
	scene.get_node("NativeRampEdgeFit").stage_automatically=false
	root.add_child(scene)
	for tick:int in 8:await physics_frame
	world=scene.get_world_3d().direct_space_state
	var review:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(REVIEW))
	var pts:=PackedVector2Array()
	for face:Array in review.full_2d_graded_triangles:
		for p:Array in face:pts.append(Vector2(p[0],p[2]))
	var hull:=Geometry2D.convex_hull(pts)
	if hull[0]==hull[-1]:hull.remove_at(hull.size()-1)
	# Offsets enclose every changed pin; both are experimental sample rings.
	var rings:Array=[]
	for width:float in [.005,.015]:
		for outline:PackedVector2Array in Geometry2D.offset_polygon(hull,width,Geometry2D.JOIN_MITER):
			var edges:Array=[]
			for i:int in outline.size():
				var a:=outline[i]
				var b:=outline[(i+1)%outline.size()]
				var t:Array[float]=[0.,1.]
				var bounds:=Rect2(a,Vector2.ZERO).expand(b).grow(.001)
				for shape:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
					if shape.disabled or not shape.shape is ConcavePolygonShape3D:continue
					var faces:PackedVector3Array=shape.shape.get_faces()
					for k:int in range(0,faces.size(),3):
						var c:=xz(shape.to_global(faces[k]))
						var d:=xz(shape.to_global(faces[k+1]))
						var e:=xz(shape.to_global(faces[k+2]))
						if not bounds.intersects(Rect2(c,Vector2.ZERO).expand(d).expand(e)):continue
						for side:Array in [[c,d],[d,e],[e,c]]:
							var q:Variant=Geometry2D.segment_intersects_segment(a,b,side[0],side[1])
							if q!=null:t.append((q-a).dot(b-a)/a.distance_squared_to(b))
				t.sort()
				var distinct:Array[float]=[]
				for x:float in t:
					if distinct.is_empty() or x-distinct[-1]>.00001:distinct.append(x)
				var samples:Array=[]
				for k:int in range(distinct.size()-1):
					var p:=a.lerp(b,distinct[k])
					var m:=a.lerp(b,(distinct[k]+distinct[k+1])*.5)
					var n:=(b-a).orthogonal().normalized()*.003
					samples.append({"break":[p.x,p.y],"on":source_hits(world,p),"mid":source_hits(world,m),"sides":[source_hits(world,m-n),source_hits(world,m+n)]})
				edges.append(samples)
			rings.append({"offset_m":width,"edges":edges})
	var stops:=stop_hits(scene)
	print("N04_OUTER_RIM "+JSON.stringify({"scope":"READ_ONLY_ORIGINAL_MOUNT","stops":stops,"rings":rings}))
	quit(int(stops!=[10,12] or rings.size()!=2))
