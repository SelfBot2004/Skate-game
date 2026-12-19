extends SceneTree
## Holds test with the native combined road scene. The fixture can be fed an
## explicit res://... scene after --. Do not run against an opened crossing.
const BASE := "res://examples/breakwater_r74/BreakwaterR74N02QA.tscn"
const KIT := preload("res://examples/breakwater_r74/n02_protections/N02ClosedProtections.tscn")
var checks := 0
var problems: Array[String] = []
var probe := CharacterBody3D.new()
var scene: Node3D
var space: PhysicsDirectSpaceState3D
var clearance_m := INF
var shape_hits := 0
var panel_ray_hits := 0
var road_side_sweeps := 0
var layout_rows: Array[Dictionary] = []

func sample_rect_gap(r:Dictionary,b:Rect2) -> float:
	var n:Vector2 = r.axis
	var d:=Vector2(-n.y,n.x)
	var c:Vector2 = r.center_xz
	var margin:=INF
	for i in 257:
		var u:=lerpf(-float(r.width)*.5,float(r.width)*.5,float(i)/256.)
		for side:float in [-.06,.06]:
			var p:=c+n*u+d*side
			var dx:=maxf(maxf(b.position.x-p.x,p.x-b.end.x),0.)
			var dz:=maxf(maxf(b.position.y-p.y,p.y-b.end.y),0.)
			margin=minf(margin,Vector2(dx,dz).length())
	return margin

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	checks += 1
	if not ok and problems.size()<35:
		problems.append(label)

func lifted(p:Vector2,y:float) -> Vector3:
	return Vector3(p.x,y,p.y)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else BASE
	var packed := load(path) as PackedScene
	if packed == null:
		quit(2)
		return
	scene=packed.instantiate()
	root.add_child(scene)
	await physics_frame
	if scene.get_node_or_null("N02ClosedProtections")==null and args.has("--install-test-kit"):
		scene.add_child(KIT.instantiate())
	var terrain := scene.get_node_or_null("R74Terrain")
	var guard := scene.get_node_or_null("N02ClosedProtections")
	if terrain==null or guard==null:
		print("N02 test requires actual grade and authored hardware")
		quit(2)
		return
	check(guard.generated, "all closed hardware installed")
	check(guard.installed.size()==6,"two terminals and PC12/PC37 on both road sides")
	check(scene.has_node("BendClosure/N02EndStop"), "original K316 terminal remains installed")
	var old := scene.get_node_or_null("BendClosure/N02EndStop") as Node3D
	var intended := Vector2(-211.3,153.8)+Vector2(.70710678,-.70710678)*.085
	check(old!=null and Vector2(old.global_position.x,old.global_position.z).distance_to(intended)<.001, "old K316 physical terminal location retained")
	var shape := CapsuleShape3D.new()
	shape.radius=.24
	shape.height=.6
	var col := CollisionShape3D.new()
	col.shape=shape
	probe.add_child(col)
	probe.collision_layer=0
	probe.collision_mask=1
	probe.position=Vector3(-210,20,150)
	root.add_child(probe)
	await physics_frame
	await physics_frame
	space=root.world_3d.direct_space_state
	for id: String in guard.installed:
		var r: Dictionary=guard.installed[id]
		probe_panel(id,r)
		var b10:=sample_rect_gap(r,Rect2(-202,151,17,12))
		var y08:=sample_rect_gap(r,Rect2(-181,153,23,11))
		check(minf(b10,y08)>.25,"tested physical guard clear of B10/Y08 with at least 0.25m margin")
		var p:Vector2=r.center_xz
		layout_rows.append({"id":id,"station_m":r.station,"center_xz":[p.x,p.y],"width_m":r.width,"B10_m":b10,"Y08_m":y08})
		if not id.begins_with("PC"):
			continue
		var s: float = guard.installed[id].station
		for offset: float in [-2.8,-1.65,0.,1.65,2.8]:
			var a: Vector3 = road_point(terrain,s-1.,offset)+Vector3.UP*.36
			var b: Vector3 = road_point(terrain,s+1.,offset)+Vector3.UP*.36
			var hit := probe.test_move(Transform3D(Basis.IDENTITY,a),b-a,null,.001)
			check(not hit,"held approach barrier stays entirely off carriageway %s/%s"%[id,offset])
			road_side_sweeps+=int(not hit)
	print(JSON.stringify({"scope":"closed N02 terminals and held crossing protecting only; no public access","checks":checks,"errors":problems,"panel_ray_hits":panel_ray_hits,"actual_capsule_stops":shape_hits,"clear_carriageway_capsule_paths":road_side_sweeps,"smallest_capsule_stop_reserve_m":clearance_m,"number_closed_panels":guard.installed.size(),"layout":layout_rows}))
	quit(0 if problems.is_empty() else 1)

func road_point(t:Node3D,s:float,u:float) -> Vector3:
	var p: Vector3=t.n02_center_at(s)
	var n: Vector2=t.n02_right_at(s)
	return Vector3(p.x+n.x*u,t.n02_surface_y(s,u),p.z+n.y*u)

func probe_panel(id:String,r:Dictionary) -> void:
	var c:Vector2=r.center_xz
	var a:Vector2=r.axis
	var d := Vector2(-a.y,a.x)
	var half := float(r.width)*.5
	for i in 13:
		var u := lerpf(-half+.095,half-.095,float(i)/12.)
		for h:float in [.32,.62,1.07]:
			var p := c+a*u
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(lifted(p-d*1.3,float(r.bottom)+h),lifted(p+d*1.3,float(r.bottom)+h),1))
			var ok: bool=not hit.is_empty() and hit.collider==r.body
			check(ok,"actual three-height %s full-width panel ray"%id)
			panel_ray_hits += int(ok)
	for u:float in [-half+.45,0.,half-.45]:
		for side:float in [-1.,1.]:
			var p := c + a*u
			# Choose an unobstructed rider-capsule centre from the actual
			# swept floor, so a raised kerb or outer taper cannot be confused
			# with the named vertical barrier. Dynamic ride QA is separate.
			var y := float(r.bottom)+.57
			for sample:int in range(-12,13):
				for lateral:float in [-.235,0.,.235]:
					var xz:=p+d*side*float(sample)*.145+a*lateral
					var down := PhysicsRayQueryParameters3D.create(lifted(xz,4.),lifted(xz,-2.),1,[r.body.get_rid()])
					var surface := space.intersect_ray(down)
					if not surface.is_empty():
						y=maxf(y,float(surface.position.y)+.326)
			check(y<float(r.bottom)+1.10,"tested capsule fits vertical closed aperture %s"%id)
			var start := lifted(p-d*side*1.45,y)
			var ks := KinematicCollision3D.new()
			var yes := probe.test_move(Transform3D(Basis.IDENTITY,start),lifted(d*side*3.,0.),ks,.001)
			var ok:bool=yes and ks.get_collider()==r.body
			check(ok,"actual capsule stops before %s side %s offset %s (%s)"%[id,side,u,str(ks.get_collider().get_path()) if yes else "none"])
			if ok:
				shape_hits+=1
				var end := start+ks.get_travel()
				var hold := (c-Vector2(end.x,end.z)).dot(d*side)
				clearance_m=minf(clearance_m,hold)
				check(hold>.25,"capsule centre remains clear of surveyed %s hold plane"%id)
