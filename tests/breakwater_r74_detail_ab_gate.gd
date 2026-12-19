extends SceneTree

const ROOT_SCENE: String = "res://examples/breakwater_r74/"
const CP16 := "BreakwaterR74WeighbridgeQA.tscn"
const DETAIL := "BreakwaterR74WeighbridgeDetailQA.tscn"

var space: PhysicsDirectSpaceState3D

func _initialize()->void:
	run.call_deferred()

func nums(v:Vector3)->Array:
	return [v.x,v.y,v.z]

func abb(box:AABB)->Array:
	return [nums(box.position),nums(box.end)]

func signature(parts:Array)->String:
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes(parts))
	return h.finish().hex_encode()

func local_path(scene:Node,node:Node)->String:
	var elements:=String(scene.get_path_to(node)).split("/")
	for i in elements.size():
		if elements[i].begins_with("@"): elements[i] = elements[i].split("@")[1]
	return "/".join(elements)

func shape_data(shape:Shape3D)->Variant:
	if shape is ConcavePolygonShape3D:return [shape.get_class(),shape.backface_collision,shape.get_faces()]
	if shape is BoxShape3D:return [shape.get_class(),shape.size]
	if shape is CapsuleShape3D:return [shape.get_class(),shape.radius,shape.height]
	if shape is CylinderShape3D:return [shape.get_class(),shape.radius,shape.height]
	if shape is SphereShape3D:return [shape.get_class(),shape.radius]
	if shape is ConvexPolygonShape3D:return [shape.get_class(),shape.points]
	return null

func capture_colliders(scene:Node)->Array:
	var out:Array=[]
	for n:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		var data:Array=[]
		var bounds:Array=[]
		var shape_types:Array=[]
		for c in n.get_children():
			if not c is CollisionShape3D:continue
			var col:=c as CollisionShape3D
			var sh:Variant=shape_data(col.shape)
			assert(sh!=null,"unrecognized real physics shape")
			data.append([col.global_transform,col.disabled,sh])
			shape_types.append(sh[0])
			if col.shape is BoxShape3D:
				var size:Vector3=col.shape.size
				bounds.append(abb(col.global_transform*AABB(-size*.5,size)))
			if col.shape is ConvexPolygonShape3D:
				var box:=AABB()
				var first:=true
				for v:Vector3 in col.shape.points:
					var gv:=col.to_global(v)
					if first:box=AABB(gv,Vector3.ZERO);first=false
					else:box=box.expand(gv)
				bounds.append(abb(box))
		var path:=local_path(scene,n)
		out.append({"path":path,"digest":signature([path,n.global_transform,n.collision_layer,n.collision_mask,data]),"types":shape_types,"bounds":bounds,"pos":nums(n.global_position)})
	return out

func capture_visuals(scene:Node)->Array:
	var out:Array=[]
	for n:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if n.mesh==null or not n.is_visible_in_tree():continue
		var path:=local_path(scene,n)
		var box:=n.global_transform*n.get_aabb()
		var mesh_array:Array=[]
		for i in n.mesh.get_surface_count(): mesh_array.append(n.mesh.surface_get_arrays(i))
		out.append({"path":path,"bounds":abb(box),"digest":signature([path,n.global_transform,mesh_array])})
	return out

func test_cols()->PackedVector2Array:
	var pts:=PackedVector2Array()
	# Independent full vertical rays across B10, Y08, actual N02, and PC37.
	for ix in 124:
		for iz in 91:
			pts.append(Vector2(-206.137+float(ix)*.424,-.047+133.+float(iz)*.391))
	return pts

func sample(q:Vector2,scene:Node)->Array:
	var omit:Array[RID]=[]
	var hits:Array=[]
	for k in 8:
		var r:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x,15.,q.y),Vector3(q.x,-4.,q.y),1,omit))
		if r.is_empty():break
		hits.append([local_path(scene,r.collider),r.position.y,nums(r.normal)])
		omit.append(r.rid)
	hits.sort_custom(func(a:Array,b:Array)->bool:
		return a[0]<b[0] if a[1]==b[1] else a[1]>b[1])
	return hits

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var path:=args[0] if args.size()>0 else ROOT_SCENE+DETAIL
	var out:=args[1] if args.size()>1 else "/tmp/native_detail.json"
	var packed:=load(path) as PackedScene
	if packed==null:quit(2);return
	var s:=packed.instantiate() as Node3D
	root.add_child(s)
	for k in 5: await physics_frame
	space=root.world_3d.direct_space_state
	var hit_rows:Array=[]
	for q in test_cols():hit_rows.append([[q.x,q.y],sample(q,s)])
	var bodies:=capture_colliders(s)
	var visuals:=capture_visuals(s)
	var fp:=FileAccess.open(out,FileAccess.WRITE)
	if fp==null:quit(3);return
	fp.store_string(JSON.stringify({"scene":path,"colliders":bodies,"visuals":visuals,"rays":hit_rows},"",true,true))
	fp.close()
	print("DETAIL_NATIVE ",JSON.stringify({"scene":path,"static_bodies":bodies.size(),"visible_mesh_instances":visuals.size(),"columns":hit_rows.size()}))
	quit()
