extends SceneTree
const DEFAULT := "res://examples/breakwater_r74/BreakwaterR74N04QA.tscn"
const FIXTURE := preload("res://examples/breakwater_r74/n04_holds/N04BasinHolds.tscn")
var checks := 0
var errors: Array[String] = []
var reserve_dist: Dictionary = {}
var ray_hits := 0
var capsule_hits := 0
var native_min_m := INF
var cap_gap_min_m := INF
var physical_stations: Array[float] = []

func _initialize() -> void:
	_run.call_deferred()

func ck(ok:bool,n:String) -> void:
	checks+=1
	if not ok:
		errors.append(n)

func v3(xz:Vector2,y:float) -> Vector3:
	return Vector3(xz.x,y,xz.y)

func _ground(space:PhysicsDirectSpaceState3D,xz:Vector2) -> float:
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(v3(xz,8.),v3(xz,-3.),1))
	return hit.position.y if not hit.is_empty() else -9.0

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	var path:=String(args[0]) if not args.is_empty() and String(args[0]).begins_with("res://") else DEFAULT
	var pack:=load(path) as PackedScene
	if pack==null:
		quit(2)
		return
	var scene:=pack.instantiate()
	root.add_child(scene)
	var kit:=scene.get_node_or_null("N04BasinHolds")
	if kit==null and "--install-test-kit" in args:
		kit=FIXTURE.instantiate()
		scene.add_child(kit)
	if kit==null:
		quit(2)
		return
	var cap:=CapsuleShape3D.new()
	cap.radius=.19
	cap.height=.50
	var c:=CharacterBody3D.new()
	c.collision_layer=0
	c.collision_mask=1
	c.position=Vector3(-98,10,144)
	var shape:=CollisionShape3D.new()
	shape.shape=cap
	c.add_child(shape)
	root.add_child(c)
	await physics_frame
	await physics_frame
	await physics_frame
	var space:=root.world_3d.direct_space_state
	var register:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"))
	var relevant:Dictionary={}
	for cross:Dictionary in register.get("physical_crossing_candidates",[]):
		if cross.road==kit.route:
			relevant[cross.id]=Vector2(cross.point_xz[0],cross.point_xz[1])
	for junction:Dictionary in register.get("junctions",[]):
		if kit.route in junction.roads:
			relevant[junction.id]=Vector2(junction.point_xz[0],junction.point_xz[1])
	ck(relevant.size()>2,"source register junctions and crossings loaded")
	ck(kit.closed_ready and kit.installed.size()==2*kit.approved_spans.size(),"all approved network caps")
	if not kit.closed_ready:
		var terrain:=scene.get_node_or_null("R74Terrain")
		print(JSON.stringify({"checks":checks,"errors":errors,"terrain_live":terrain.get(kit.native_prefix+"_installed") if terrain else null,"reported_spans":str(terrain.get(kit.native_prefix+"_spans")) if terrain else ""}))
		quit(2)
		return
	for id:String in kit.installed.keys():
		var data:Dictionary=kit.installed[id]
		var at:Vector2=data.xz
		var axis:Vector2=data.axis
		var normal:=Vector2(-axis.y,axis.x)
		var width:float=data.width
		var body:StaticBody3D=data.body

		var s:float=data.station
		var cap_s:float=data.terminal
		physical_stations.append(s)
		var annotated:=false
		var inset:=float(data.inset_m)
		var required_inset:=.18
		ck(absf(inset-required_inset)<.0001,"declared cap inset "+id)
		for span:Vector2 in kit.approved_spans:
			annotated=annotated or absf(s-span.x-inset)<.0001 or absf(s-span.y+inset)<.0001
		ck(annotated,"expected held cap "+id)
		var measured_left:float=float(data.formed_min_u)
		var measured_right:float=float(data.formed_max_u)
		ck(absf(width-measured_right+measured_left-.1)<.0001,"full measured asymmetric cap coverage "+id)
		ck(absf(absf(s-cap_s)-inset)<.0001,"strict authored station "+id)
		var t:=scene.get_node("R74Terrain")
		var hard:Vector3=t.call(kit.native_prefix+"_center_at",cap_s)
		var hard_across:Vector2=t.call(kit.native_prefix+"_right_at",cap_s)
		var hard_center:=Vector2(hard.x,hard.z)+hard_across*float(data.offset_mid)
		var outward:=signf((hard_center-at).dot(normal))
		for u:float in [-width*.5,0.,width*.5]:
			var shell_edge:=hard_center+hard_across*u
			var screen_edge:=at+axis*u
			var clearance:float=(shell_edge-screen_edge).dot(normal)*outward-.09
			cap_gap_min_m=minf(cap_gap_min_m,clearance)
			ck(clearance>.012,"bars fully inside actual hard edge "+id+str(u))
		for i in 29:
			var centre:=at+axis*lerpf(-width*.5+.031,width*.5-.031,float(i)/28)
			for y:float in [.47,.78,1.07]:
				var query:=PhysicsRayQueryParameters3D.create(v3(centre+normal*.55,float(data.bottom)+y),v3(centre-normal*.55,float(data.bottom)+y),1)
				var impact:=space.intersect_ray(query)
				var ok:bool=not impact.is_empty() and impact.collider==body
				ray_hits+=int(ok)
				ck(ok,"exact physical panel ray "+id)
		for ratio:float in [-.98,-.88,-.65,-.585,-.55,-.275,0.,.275,.55,.585,.65,.88,.98]:
			var x:=float(data.width)*.5*ratio
			for approach:float in [-1.,1.]:
				var centre:=at+axis*x
				var floor_y:float=-9.0
				for uoff:float in [-.185,0.,.185]:
					for off:float in [.33,.52,.72,.9,1.08,1.2]:
						floor_y=maxf(floor_y,_ground(space,centre+axis*uoff+normal*(approach*off)))
				var col:=KinematicCollision3D.new()
				var start:=v3(centre+normal*(approach*1.18),floor_y+.265)
				var hit:=c.test_move(Transform3D(Basis.IDENTITY,start),v3(normal*(-approach*2.36),0.),col,.001)
				var target:=col.get_collider() as Node3D if hit else null
				var ok:bool=target==body
				ck(ok,"%s capsule off %.2f side %f hit %s"%[id,x,approach,str(target.name if target else "none")])
				capsule_hits+=int(ok)
				if ok and approach==-outward:
					native_min_m=minf(native_min_m,(hard_center+hard_across*x-centre).dot(normal)*outward+1.18-col.get_travel().length())
		var anchors:Dictionary=relevant
		for key:String in anchors:
			var p:Vector2=anchors[key]
			var poly:PackedVector2Array=data.footprint
			for j in poly.size():
				var q:=Geometry2D.get_closest_point_to_segment(p,poly[j],poly[(j+1)%poly.size()])
				reserve_dist[key]=minf(float(reserve_dist.get(key,INF)),p.distance_to(q))
	ck(native_min_m>.24,"capsule stop physically protects hard edge")
	ck(scene.get_node_or_null("N02ClosedProtections")!=null and scene.get_node_or_null("BendClosure/N02EndStop")!=null,"older N02 and K3-16 closures retained")
	var old:=scene.get_node_or_null("P75ApproachHolds")
	ck(old!=null and old.closed_ready and old.installed.size()==4,"CP18 P75 keeps all four physical screens")
	ck(get_nodes_in_group("n02_east_terminal_guard").size()==2,"CP19 keeps both N02 east screens")
	ck(get_nodes_in_group("p75_road_terminal_guard").size()==4 and get_nodes_in_group(kit.native_prefix+"_terminal_guard").size()==2*kit.approved_spans.size(),"only new screens participate in terminal identity")
	ck(get_nodes_in_group("e02_terminal_guard").size()==4,"CP20 keeps all four E02 screens")
	ck(get_nodes_in_group("n03_terminal_guard").size()==10,"CP21 retains all ten N03 screens")
	for key:String in reserve_dist:
		ck(float(reserve_dist[key])>4.0,"registered node separated from physical cap: "+key)
	print(JSON.stringify({"checks":checks,"errors":errors,"capsule_stops":capsule_hits,"native_panel_rays":ray_hits,"minimum_capsule_stop_before_hard_end_m":native_min_m,"reserve_anchor_clearance_m":reserve_dist,"cap_stations":physical_stations,"min_panel_before_true_hard_edge_m":cap_gap_min_m,"status":"NO_BASIN_JUNCTION_OR_CROSSING_OPENING"}))
	quit(int(not errors.is_empty()))
