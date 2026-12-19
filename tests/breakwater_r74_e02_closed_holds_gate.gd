extends SceneTree
const DEFAULT := "res://examples/breakwater_r74/BreakwaterR74E02QA.tscn"
const FIXTURE := preload("res://examples/breakwater_r74/e02_holds/E02ClosedRoadHolds.tscn")
var checks := 0
var errors: Array[String] = []
var reserve_dist: Dictionary = {}
var ray_hits := 0
var capsule_hits := 0
var native_min_m := INF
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
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(v3(xz,6.),v3(xz,-.3),1))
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
	var kit:=scene.get_node_or_null("E02ClosedRoadHolds")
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
	ck(kit.closed_ready and kit.installed.size()==4,"four fully surveyed E02 caps")
	if not kit.closed_ready:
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
		var expected:Dictionary={"E02SouthOuterHold":52.16,"E02SouthReserveHold":78.84,"E02NorthReserveHold":96.16,"E02NorthOuterHold":144.84}
		ck(expected.has(id) and absf(s-float(expected.get(id,0.)))<.0001,"expected E02 cap "+id)
		ck(absf(absf(s-cap_s)-.16)<.0001,"strict authored station "+id)
		var t:=scene.get_node("R74Terrain")
		var inside:Vector3=t.call("e02_center_at",s-float(data.offset_sign)*.10)
		var outward:=signf((Vector2(inside.x,inside.z)-at).dot(normal))
		var axial_halfstop:float=absf((Vector2(inside.x,inside.z)-at).dot(normal))*.9
		ck(axial_halfstop>.088,"solid collider ends before true hard cap "+id)
		for i in 29:
			var centre:=at+axis*lerpf(-width*.5+.031,width*.5-.031,float(i)/28)
			for y:float in [.47,.78,1.07]:
				var query:=PhysicsRayQueryParameters3D.create(v3(centre+normal*.55,float(data.bottom)+y),v3(centre-normal*.55,float(data.bottom)+y),1)
				var impact:=space.intersect_ray(query)
				var ok:bool=not impact.is_empty() and impact.collider==body
				ray_hits+=int(ok)
				ck(ok,"exact physical panel ray "+id)
		for x:float in [-6.20,-5.61,-4.10,-3.72,-3.5,-1.75,0.,1.75,3.5,3.72,4.10,5.61,6.20]:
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
					native_min_m=minf(native_min_m,absf((Vector2(inside.x,inside.z)-at).dot(normal))+.06+1.18-col.get_travel().length())
		var anchors:Dictionary={"J07 node":Vector2(84,137),"J17 node":Vector2(42,7),"J18 node":Vector2(76,116),"PC03":Vector2(80.03,126.579),"PC35":Vector2(81.098,129.382)}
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
	ck(get_nodes_in_group("p75_road_terminal_guard").size()==4 and get_nodes_in_group("e02_terminal_guard").size()==4,"only E02 screens participate in new terminal identity")
	for key:String in reserve_dist:
		ck(float(reserve_dist[key])>4.0,"registered node separated from physical cap: "+key)
	print(JSON.stringify({"checks":checks,"errors":errors,"capsule_stops":capsule_hits,"native_panel_rays":ray_hits,"minimum_capsule_stop_before_hard_end_m":native_min_m,"reserve_anchor_clearance_m":reserve_dist,"cap_stations":physical_stations,"status":"NO_E02_THROUGH_LINK_OR_J07_OPENING"}))
	quit(int(not errors.is_empty()))
