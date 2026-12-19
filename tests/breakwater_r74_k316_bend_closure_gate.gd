extends SceneTree
## Closed guard acceptance. Default uses original north scene plus the guard
## (static site proof); pass an integrated scene after -- to additionally
## measure its finished centerline and exact paved stop margin.
const BASE := preload("res://examples/breakwater_r74/BreakwaterR74K316NorthQAPreview.tscn")
const KIT := preload("res://examples/breakwater_r74/bend_closure/K316BendClosure.tscn")
const END := Vector2(-211.3,153.8)
const D := Vector2(0.707106781,-0.707106781)
const N := Vector2(0.707106781,0.707106781)
const R := .24
var checks := 0
var failed: Array[String] = []
var gate_hits := 0
var bowl_hits := 0
var broad_guard_rays := 0
var clear_runout_capsule_segments := 0
var min_guard_to_center_m := INF
var min_gate_stop_reserve_m := INF
var capsule := CharacterBody3D.new()
var terrain: Node3D
var stage: Node3D
var yard: Node3D

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	checks += 1
	if not ok and failed.size()<30:
		failed.append(label)

func near_y(p:Vector2) -> float:
	return terrain.macro_y(p)

func v3(p:Vector2,y:float) -> Vector3:
	return Vector3(p.x,y,p.y)

func bump(a:Vector2,b:Vector2,height:float,group:String,allow_old:=false) -> void:
	var motion := KinematicCollision3D.new()
	var start := Transform3D(Basis.IDENTITY,v3(a,height))
	var hit := capsule.test_move(start,v3(b-a,0),motion,.001)
	var body := motion.get_collider() as Node if hit else null
	var right := body != null and (body.is_in_group(group) or (allow_old and body.name=="BowlClosure"))
	check(right,"sweep %s from %s to %s hit %s" % [group,a,b,body])
	if right and group=="k316_bend_terminal_guard":
		gate_hits += 1
		var stop3 := start.origin+motion.get_travel()
		var relative := Vector2(stop3.x,stop3.z)-END
		# Positive geometric stop margin before final centerline station.
		min_gate_stop_reserve_m = minf(min_gate_stop_reserve_m,-relative.dot(D))
	if right and group=="k316_bend_bowl_guard":
		bowl_hits += 1

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var chosen: PackedScene = BASE if args.is_empty() else load(args[0])
	stage = chosen.instantiate()
	root.add_child(stage)
	await physics_frame
	terrain=stage.get_node("R74Terrain")
	if args.is_empty():
		stage.add_child(KIT.instantiate())
	yard = stage.get_node_or_null("BendClosure")
	check(yard != null and yard.generated,"closed hardware loaded on validated formation")
	if yard==null or not yard.generated:
		print(failed)
		quit(1)
		return
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = R
	shape.height = .6
	col.shape = shape
	capsule.add_child(col)
	capsule.collision_mask=1
	capsule.collision_layer=0
	capsule.position=Vector3(0,5,0)
	root.add_child(capsule)
	await physics_frame
	await physics_frame
	var space := root.world_3d.direct_space_state
	for i in 21:
		var offset := lerpf(-2.33,2.33,float(i)/20.)
		for y in [.15,.4,.85]:
			var p := END + N*offset
			var a := v3(p-D*2.,near_y(END)+y)
			var b := v3(p+D*1.3,a.y)
			var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
			var ok: bool = not ray.is_empty() and ray.collider.is_in_group("k316_bend_terminal_guard")
			check(ok,"N02 full-width blocked %f @ %f" % [offset,y])
			broad_guard_rays += int(ok)
	for i in 14:
		var offset := lerpf(-2.29,2.29,float(i)/13.)
		var p := END+N*offset
		bump(p-D*3,p+D*1.8,near_y(END)+.34,"k316_bend_terminal_guard")
	for x:float in [-225.97,-225.0,-223.2,-221.4,-218.5,-215.3,-211.5,-209.,-208.57]:
		var a := Vector2(x,164.53)
		var b := Vector2(x,166.91)
		for y:float in [.34,.53]:
			bump(a,b,near_y(a)+y,"k316_bend_bowl_guard")
	for z:float in [165.63,165.68,165.725,165.89,166.49,166.74,166.75,166.76,166.82,167.1]:
		var a := Vector2(-227.57,z)
		var b := Vector2(-225.32,z)
		bump(a,b,near_y(a)+.34,"k316_bend_bowl_guard",true)
	for o:float in [-1.15,0.,1.15]:
		var dir := N+0.44*D
		var p := Vector2(-226.18,165.66)+Vector2(o,0.)
		if o<0.0: p.y = 166.4
		bump(p-dir*1.,p+dir*1.5,near_y(p)+.34,"k316_bend_bowl_guard",true)
	check(min_gate_stop_reserve_m>.15,"capsule stopped physically before finished pavement tip")
	var center := Callable(terrain,"bend_center_at")
	check(args.is_empty() or center.is_valid(),"integration supplies exact centerline")
	var integrated := false
	if not args.is_empty() and center.is_valid():
		integrated = true
		var len:float = terrain.bend_length_m
		for i in range(1,121):
			var s := lerpf(.001,len-5.5,float(i)/120.)
			var p: Vector3 = center.call(s)
			var q := Vector2(p.x,p.z)
			var d0 := q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(-226.22,166.75),Vector2(-226.22,165.65)))
			var d1 := q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(-226.22,165.65),Vector2(-208.5,165.65)))
			min_guard_to_center_m = minf(min_guard_to_center_m,minf(d0,d1)-.17)
			check(minf(d0,d1)-.17>=1.75,"guard stays outside paved width at chainage %.2f"%s)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.8,p-Vector3.UP*.25,1))
			check(not hit.is_empty() and hit.collider.get_parent().name=="BendPavement","runout floor from survey at chainage %.2f"%s)
		var stop_n := Vector3(N.x,0.,N.y)
		for offset:float in [-1.25,0.,1.25]:
			for i in range(44):
				var s0 := len-5.5 + float(i)*.1
				var from: Vector3 = center.call(s0) + stop_n*offset + Vector3.UP*.35
				var to: Vector3 = center.call(s0+.1) + stop_n*offset + Vector3.UP*.35
				var hit := capsule.test_move(Transform3D(Basis.IDENTITY,from),to-from,null,.001)
				check(not hit,"clear actual capsule in 4.4m pre-terminal braking zone %.2f @ %.2f"%[s0,offset])
				clear_runout_capsule_segments += int(not hit)
		# The actual cast hits behind the advance brake cue; evidence of native geometry only,
		# not a rider-deceleration endorsement (independent route_contact).
		check(len>22 and min_gate_stop_reserve_m>0,"native runout + positive cap clearance")
	print(JSON.stringify({"scope":"closed guard physical proof, no traffic or skate-route certification","integrated_bend":integrated,"checks":checks,"clear_runout_capsule_segments":clear_runout_capsule_segments,"terminal_panel_rays":broad_guard_rays,"terminal_capsule_sweeps":gate_hits,"bowl_capsule_sweeps":bowl_hits,"minimum_center_stop_before_pavement_tip_m":min_gate_stop_reserve_m,"center_to_guard_edge_m":min_guard_to_center_m if integrated else null,"errors":failed}))
	quit(0 if failed.is_empty() else 1)
