extends "res://tests/n05_welfare_bounded_baseline_control.gd"
## Compare exact nearby terrain triangles and the dynamically ray-grounded
## box. This is diagnostic only; it cannot override the parent strict gate.
func candidate_scene()->String:
	return "res://examples/breakwater_r74/n05_welfare_bounded/BreakwaterN05WelfareBoundedQA.tscn"

func require_authored_seat()->bool:
	return not "--unseated" in OS.get_cmdline_user_args()

func run()->void:
	var output:Array[Dictionary]=[]
	for side:String in [baseline_scene(),candidate_scene()]:
		var scene:Node3D=(load(side) as PackedScene).instantiate()
		var seat:=scene.get_node_or_null("N05Y02AuthoredSeat")
		if not require_authored_seat() and seat!=null:seat.free()
		root.add_child(scene)
		for _j:int in 12:await physics_frame
		var t:=scene.get_node("R74Terrain")
		var macro:StaticBody3D=t.get_node("MacroFormationCollision")
		var pos:=Vector2(-217.5,100.)
		var triangles:Array[String]=[]
		for collision:CollisionShape3D in macro.find_children("*","CollisionShape3D",true,false):
			if not collision.shape is ConcavePolygonShape3D:continue
			var faces:PackedVector3Array=collision.shape.get_faces()
			for tri:int in range(0,faces.size(),3):
				var q:Array[Vector3]=[]
				var box:=Rect2()
				for i:int in 3:
					var w:Vector3=collision.global_transform*faces[tri+i]
					var xz:=Vector2(w.x,w.z)
					box=Rect2(xz,Vector2.ZERO) if i==0 else box.expand(xz)
					q.append(w)
				if not box.intersects(Rect2(pos-Vector2.ONE*4.,Vector2.ONE*8.),true):continue
				var raw:Array[String]=[]
				for x:Vector3 in q:raw.append(var_to_bytes(x).hex_encode())
				raw.sort()
				triangles.append("|".join(raw))
		triangles.sort()
		var world:=scene.get_world_3d().direct_space_state
		var rays:Array[Array]=[]
		var box_body:=scene.get_node_or_null("Pass2WesternFreight/Y02GoodsBox2") as StaticBody3D
		var skip:Array[RID]=[]
		if box_body!=null and require_authored_seat():skip.append(box_body.get_rid())
		for delta:float in [-.005,0.,.005]:
			var q:=pos+Vector2(delta,0.)
			var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x,6.,q.y),Vector3(q.x,-4.,q.y),1,skip))
			if not hit.is_empty():rays.append([stable_path(scene,hit.collider),hit.position.y,hit.normal.x,hit.normal.y,hit.normal.z])
			else:rays.append([])
		geometry(scene)
		output.append({"path":side,"triangle_count":triangles.size(),"triangle_sha":"\n".join(triangles).sha256_text(),"rays":rays})
		scene.free()
	print("N05_Y02_MACRO_DIAGNOSTIC ",JSON.stringify(output))
	quit(0)
