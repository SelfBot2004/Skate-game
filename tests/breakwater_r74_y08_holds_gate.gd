extends SceneTree
const BASE := "res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn"
const PACK := preload("res://examples/breakwater_r74/y08_holds/Y08ClosedYardHolds.tscn")
var checks:=0
var errors: Array[String]=[]
var space:PhysicsDirectSpaceState3D
var sweeps:=0
var queue_sweeps:=0
var staff_sweeps:=0
var staff_ab_pairs:=0
var staff_datum_holds: Array[Dictionary]=[]
var shared_corner_stops:=0
var vehicle_stops:=0
var height_range: Array[float]=[INF,-INF]
var minimum_end_margin_m:=INF
var minimum_k316_pc37_margin_m:=INF
var minimum_staff_side_margin_m:=INF

func _initialize() -> void:
	run.call_deferred()

func ck(ok:bool,n:String) -> void:
	checks+=1
	if not ok and errors.size()<45: errors.append(n)

func p3(p:Vector2,y:float) -> Vector3:
	return Vector3(p.x,y,p.y)

func _physics_probe(shape:Shape3D) -> CharacterBody3D:
	var body:=CharacterBody3D.new()
	var col:=CollisionShape3D.new()
	col.shape=shape
	body.collision_mask=1
	body.collision_layer=0
	body.position=Vector3(-210,30,159)
	body.add_child(col)
	root.add_child(body)
	return body

func _sweep_hits(probe:CharacterBody3D,start:Vector3,offset:Vector3,target:Node3D,what:String) -> KinematicCollision3D:
	var impact:=KinematicCollision3D.new()
	var hit:=probe.test_move(Transform3D(Basis.IDENTITY,start),offset,impact,.001)
	ck(hit and impact.get_collider()==target,what+" (hit="+str(impact.get_collider().name if hit else "none")+")")
	return impact if hit and impact.get_collider()==target else null

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var path:=args[0] if not args.is_empty() and args[0].begins_with("res://") else BASE
	var pack := load(path) as PackedScene
	if pack==null:
		quit(2)
		return
	var scene:=pack.instantiate()
	root.add_child(scene)
	await physics_frame
	var fixture:=scene.get_node_or_null("Y08ClosedYardHolds")
	if fixture==null and "--install-test-kit" in args:
		fixture=PACK.instantiate()
		scene.add_child(fixture)
	if fixture==null:
		print("No Y08 holds in requested scene.")
		quit(2)
		return
	ck(fixture.ready_held and fixture.installed.size()==4,"four closed surveyed sectors")
	var n02:=scene.get_node_or_null("N02ClosedProtections")
	ck(n02!=null and n02.generated and n02.installed.has("PC37SouthHold"),"PC37 held both sides")
	if n02==null or not n02.installed.has("PC37SouthHold"):
		quit(2)
		return
	var old:=scene.get_node_or_null("BendClosure/N02EndStop") as Node3D
	ck(old!=null and Vector2(old.global_position.x,old.global_position.z).distance_to(Vector2(-211.3,153.8)+Vector2(.70710678,-.70710678)*.085)<.001,"original earlier K3-16 terminal unchanged")
	var cap:=CapsuleShape3D.new()
	cap.radius=.24
	cap.height=.6
	var person:=_physics_probe(cap)
	var envelope:=BoxShape3D.new()
	envelope.size=Vector3(9.8,3.60,2.55)
	var vehicle:=_physics_probe(envelope)
	await physics_frame
	await physics_frame
	space=root.world_3d.direct_space_state
	for s:Dictionary in fixture.installed.values():
		var c:Vector2=s.centre
		var axis:Vector2=s.axis
		var n:=Vector2(-axis.y,axis.x)
		var half := float(s.length)*.5
		for i in 23:
			var lateral:=lerpf(-half+.033,half-.033,float(i)/22.)
			for y:float in [.28,.52,1.06]:
				var a:=p3(c+axis*lateral+n*1.1,float(s.bottom)+y)
				var b:=p3(c+axis*lateral-n*1.1,float(s.bottom)+y)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
				ck(not hit.is_empty() and hit.collider==s.body,"exact closed panel ray: "+String(s.id))
		for i in 9:
			var lateral:=lerpf(-half+.22,half-.22,float(i)/8.)
			var r:=c+axis*lateral
			for side:float in [-1.,1.]:
				var col:=KinematicCollision3D.new()
				var found:=person.test_move(Transform3D(Basis.IDENTITY,p3(r+n*side*.72,float(s.bottom)+.71)),p3(-n*side*1.44,0.),col,.001)
				var what:=col.get_collider() as Node3D if found else null
				# At an intentional miter, the orthogonal adjoining guard may
				# legitimately catch the swept capsule first. Require a real
				# installed hold from this assembly, never any collision.
				var corner := i==0 or i==8
				var welded: bool = what!=null and corner and what!=s.body and what.get_parent()==fixture and what.is_in_group("y08_held_yard_boundary")
				var ok: bool = what==s.body or welded
				ck(ok,"capsule blocked by guarded corner or exact panel: "+String(s.id))
				shared_corner_stops+=int(welded)
				sweeps+=int(ok)
	for i in 41:
		for zoff:float in [-1.475,0.,1.475]:
			var x:=lerpf(-180.4,-158.6,float(i)/40.)
			var origin:=Vector3(x,3,158.6+zoff)
			var q:=PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*4,1)
			var hit := space.intersect_ray(q)
			ck(not hit.is_empty(),"continuous floor below whole swept rigid envelope")
			if not hit.is_empty():
				height_range[0]=minf(height_range[0],float(hit.position.y))
				height_range[1]=maxf(height_range[1],float(hit.position.y))
				q.exclude=[hit.rid]
				ck(space.intersect_ray(q).is_empty(),"no competing under-floor owner in queue")
	var y:=height_range[1]+1.8+.031
	for lateral:float in [-.20,0.,.20]:
		var z:=158.6+lateral
		for both:bool in [false,true]:
			var x0:=-175.5 if not both else -163.5
			var x1:=-163.5 if not both else -175.5
			var blocked:=vehicle.test_move(Transform3D(Basis.IDENTITY,Vector3(x0,y,z)),Vector3(x1-x0,0,0),null,.001)
			ck(not blocked,"native unobstructed rigid specimen envelope inside reserve, not a turning model")
			queue_sweeps+=int(not blocked)
		for to_west:bool in [true,false]:
			var x0:=-175.5 if to_west else -163.5
			var delta:=-5.5 if to_west else 5.5
			var target_id:="Y08WestStaffVehicleDivider" if to_west else "Y08EastTerminal"
			var a:=Vector3(x0,y,z)
			var hit:=_sweep_hits(vehicle,a,Vector3(delta,0,0),fixture.get_node(target_id),"actual locked vehicle box stops before yard limits")
			if hit:
				var x_result:=x0+hit.get_travel().x
				var m:=x_result-4.9+181. if to_west else -158.-(x_result+4.9)
				minimum_end_margin_m=minf(minimum_end_margin_m,m)
				ck(m>.12,"full vehicle shell remains inside surveyed yard after hold")
				vehicle_stops+=1
	# ACC-B10 corridor is 2m wide at x=-183. These real normal-layer paths
	# do not cross the PC37 end; proof is no new divider obstruction.
	for xpos:float in [-183.68,-183.30,-183.,-182.68,-182.32]:
		for reverse:bool in [false,true]:
			var from:=152.55 if not reverse else 162.51
			var to:=162.51 if not reverse else 152.55
			var bottom:=0.
			for q in 44:
				var zs:=lerpf(from,to,float(q)/43.)
				var floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xpos,2.5,zs),Vector3(xpos,-1,zs),1))
				ck(not floor.is_empty(),"native support under surveyed staff corridor")
				if not floor.is_empty(): bottom=maxf(bottom,float(floor.position.y))
			var a:=Transform3D(Basis.IDENTITY,Vector3(xpos,bottom+.328,from))
			var motion:=Vector3(0,0,to-from)
			var live:=KinematicCollision3D.new()
			var blocked:=person.test_move(a,motion,live,.001)
			for s: Dictionary in fixture.installed.values(): s.body.collision_layer=0
			await physics_frame
			var base:=KinematicCollision3D.new()
			var initial:=person.test_move(a,motion,base,.001)
			var unchanged:=blocked==initial and (not blocked or (live.get_collider()==base.get_collider() and live.get_travel().distance_to(base.get_travel())<0.00005))
			for s: Dictionary in fixture.installed.values(): s.body.collision_layer=1
			await physics_frame
			ck(unchanged and (not blocked or not live.get_collider().is_in_group("y08_held_yard_boundary")),"staff corridor has identical actual A/B obstacles behind PC37")
			staff_ab_pairs+=int(unchanged)
			staff_sweeps+=int(not blocked)
			if blocked:
				staff_datum_holds.append({"x":xpos,"reverse":reverse,"body":str(live.get_collider().get_path()),"travel_m":live.get_travel().length()})
	var west:Dictionary=fixture.installed["Y08WestStaffVehicleDivider"]
	var west_edge:=float(west.centre.x)-.05
	minimum_staff_side_margin_m=west_edge-(-182.)
	var pc:Dictionary=n02.installed["PC37SouthHold"]
	var pc_east:float=pc.center_xz.x+absf(pc.axis.x)*float(pc.width)*.5+.06
	minimum_k316_pc37_margin_m=west_edge-pc_east
	ck(minimum_staff_side_margin_m>1.0 and minimum_k316_pc37_margin_m>.70,"staff boundary and existing PC37 furniture independent")
	print(JSON.stringify({"scope":"closed Y08 queue and staff/vehicle boundary only","checks":checks,"errors":errors,"yard_capsule_stops":sweeps,"rigid_box_clear_paths":queue_sweeps,"rigid_box_gate_stops":vehicle_stops,"staff_inside_corridor_paths":staff_sweeps,"staff_exact_ab_pairs":staff_ab_pairs,"pre_existing_staff_obstacles":staff_datum_holds,"shared_corner_capsule_stops":shared_corner_stops,"vehicle_minimum_end_reserve_m":minimum_end_margin_m,"staff_edge_reserve_m":minimum_staff_side_margin_m,"pc37_furniture_reserve_m":minimum_k316_pc37_margin_m,"swept_floor_range_m":height_range,"width_m":2.55,"length_m":9.8}))
	quit(0 if errors.is_empty() else 1)
