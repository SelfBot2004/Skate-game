extends SceneTree
var count:=0
var errors:int=0
const DEFAULT:="res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn"

func _initialize() -> void:
	_run.call_deferred()

func check(ok:bool, message:String) -> void:
	count+=1
	if not ok:
		errors+=1
		push_error(message)

func probe(shape:Shape3D) -> CharacterBody3D:
	var c:=CharacterBody3D.new()
	c.collision_mask=1
	c.collision_layer=0
	c.position=Vector3(-200,20,155)
	var s:=CollisionShape3D.new()
	s.shape=shape
	c.add_child(s)
	root.add_child(c)
	return c

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	var scene:Node = (load(args[0] if args.size()>0 else DEFAULT) as PackedScene).instantiate()
	root.add_child(scene)
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.17
	capsule.height=.38
	var inspector:=probe(capsule)
	var shape:=BoxShape3D.new()
	shape.size=Vector3(9.80,3.60,2.55)
	var specimen:=probe(shape)
	await physics_frame
	await physics_frame
	await physics_frame
	var kit:=scene.get_node_or_null("Y08IsolationEquipment")
	if kit==null or not kit.ready_isolated:
		push_error("Y08 equipment failed to stage.")
		quit(2)
		return
	var space:=root.world_3d.direct_space_state
	var art:=kit.get_node("BatchedIsolationServiceAssets") as MeshInstance3D
	var box:=art.get_aabb()
	check(kit.groups.size()==6,"all six original equipment meshes")
	check(art.mesh.get_surface_count()==7,"seven batched finish materials")
	check(float(box.end.z)<=156.55 and float(box.position.z)>=153.46 and float(box.end.x)<=-169.65 and float(box.position.x)>=-178.15,"visible mesh fits service reservation")
	var nearest:=INF
	for k:String in kit.groups:
		var rec:Dictionary=kit.groups[k]
		var b:StaticBody3D=rec.body
		var d:Vector3=rec.dim

		nearest=minf(nearest,157.125-float(rec.footprint.end.y))
		for i:float in [-.4,-.25,0.,.25,.4]:
			for j:float in [-.4,0.,.4]:
				var start:=b.global_transform*Vector3(d.x*i,3.,d.z*j)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*3.03,1))
				check(not hit.is_empty() and hit.collider==b,"native down ray "+k)
		for direction:float in [-1.,1.]:
			var transform:=Transform3D(Basis.IDENTITY,b.global_transform*Vector3(.0,maxf(.225,minf(.44,d.y*.5)),direction*(d.z*.5+.41)))
			var hit:=KinematicCollision3D.new()
			var contact:=inspector.test_move(transform,b.global_transform.basis*Vector3(0,0,-direction*.90),hit,.001)
			check(contact and hit.get_collider()==b,"native off-strip equipment collision "+k)
	check(nearest>.575,"inflated collider bounds retain 0.575m clearance to test envelope")
	var queue_clear:=0
	for offset:float in [-.2,0.,.2]:
		for direction:float in [-1.,1.]:
			var centre:=Vector3(-169.5-direction*6.,2.535,158.6+offset)
			var clear:=not specimen.test_move(Transform3D(Basis.IDENTITY,centre),Vector3(direction*12.,0,0),null,.001)
			check(clear,"12m straight native queue envelope retained")
			queue_clear+=int(clear)
	print(JSON.stringify({"checks":count,"fails":errors,"native_queue_sweeps":queue_clear,"min_inflated_equipment_clearance_to_queue_m":nearest,"visibility_bounds":str(box),"closed":true}))
	quit(int(errors>0))
