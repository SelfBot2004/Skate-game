extends SceneTree
func _initialize():
	call_deferred("run")
func query(body: CharacterBody3D, start: Vector3, step: Vector3, recovery: bool) -> bool:
	var args := PhysicsTestMotionParameters3D.new()
	args.from = Transform3D(Basis.IDENTITY,start)
	args.motion = step
	args.margin = body.safe_margin
	args.recovery_as_collision = recovery
	args.max_collisions = 6
	var result := PhysicsTestMotionResult3D.new()
	return PhysicsServer3D.body_test_motion(body.get_rid(), args, result)
func run():
	var road := StaticBody3D.new()
	var mesh := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	mesh.shape=concave
	road.add_child(mesh)
	root.add_child(road)
	var body := CharacterBody3D.new()
	body.safe_margin=.001
	body.collision_layer=2
	var capsule := CapsuleShape3D.new()
	capsule.height=.6
	capsule.radius=.24
	var node := CollisionShape3D.new()
	node.shape=capsule
	body.add_child(node)
	root.add_child(body)
	body.position=Vector3(0,5,0)
	var totals := []
	for fold in [0.,-.00015,-.0006,.0006]:
		var h := .01
		var a := Vector3(0,0,-2)
		var b := Vector3(0,0,2)
		var c := Vector3(-2,-2*h,0)
		var d := Vector3(2,2*(h+fold),0)
		concave.set_faces(PackedVector3Array([a,b,c,a,d,b]))
		await physics_frame
		await physics_frame
		var group := []
		for x in [-.055,-.025,-.001]:
			for g in [.00081,.00087,.00094,.00099,.00102,.00107]:
				var start := Vector3(x,capsule.height/2+h*x+g,0)
				var req := Vector3(.068,.068*h,0)
				var line := PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*2,1)
				line.hit_back_faces=true
				var floor_hit:=body.get_world_3d().direct_space_state.intersect_ray(line)
				if floor_hit.get("collider")!=road:
					print("NO RAY ",floor_hit); quit(2); return
				group.append([x,g,query(body,start,Vector3.ZERO,true),query(body,start,req,false),query(body,start,req,true),query(body,start+req,Vector3.ZERO,true),floor_hit.face_index])
		totals.append([fold,group])
	print("FACET_CONTROL ", JSON.stringify(totals))
	quit()
