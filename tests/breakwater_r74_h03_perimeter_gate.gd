extends SceneTree
## Closed H03 staging is not an access assessment. Proves full perimeter
## guard continuity at normal rider height, including the inherited welds.
const SCENE := "res://examples/breakwater_r74/BreakwaterR74H03BowlQA.tscn"
const PROBE := preload("res://examples/breakwater_r74/h03_perimeter/h03_closed_perimeter.gd")
var checks := 0
var failures: Array[String] = []
var column_hits := 0
var sweeps := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool,description: String) -> void:
	checks += 1
	if not ok and failures.size()<32: failures.append(description)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size()==1 else SCENE
	var packed := load(path) as PackedScene
	if packed == null:
		quit(2)
		return
	var stage := packed.instantiate() as Node3D
	root.add_child(stage)
	for i in 3: await physics_frame
	var perimeter := stage.get_node_or_null("H03ClosedPerimeter")
	if perimeter==null or not perimeter.installed:
		printerr("H03 full prototype perimeter unavailable")
		quit(2)
		return
	var t := stage.get_node("R74Terrain")
	var world := stage.get_world_3d().direct_space_state
	var pts := [Vector2(-226.22,165.65),PROBE.NORTH_EAST,PROBE.SOUTH_EAST,PROBE.SOUTH_WEST,Vector2(-226.22,165.65)]
	var guards: Array[RID] = []
	var reject: Array[RID] = []
	for part: StaticBody3D in stage.find_children("*","StaticBody3D",true,false):
		if part.is_in_group(&"h03_closed_perimeter_panel") or part.is_in_group(&"k316_bend_bowl_guard") or part.name=="BowlClosure":
			guards.append(part.get_rid())
			check(part.get_children().filter(func(n): return n is CollisionShape3D).size()==1,"invalid fence collision "+str(part.name))
		else:
			reject.append(part.get_rid())
	check(guards.size() == perimeter.panel_count+3,"unexpected inherited guard count")
	check(perimeter.get_children().size()==perimeter.panel_count+1 and perimeter.markers>8,"closed-project art roster mismatch")
	check(perimeter.find_children("*","MeshInstance3D",true,false).size()==12,"steel render batches changed")

	var player := CapsuleShape3D.new()
	player.radius = .32
	player.height = 1.10
	for edge in 4:
		var a: Vector2 = pts[edge]
		var b: Vector2 = pts[edge+1]
		var n := Vector2(b.y-a.y,a.x-b.x).normalized()
		var count := ceili(a.distance_to(b)/.185)
		for i in count+1:
			# Ray at every corner and between panels, including old/new join.
			var p := a.lerp(b,float(i)/count)
			var level: float = t.macro_y(p+n*.12)
			check(is_finite(level),"guard has no exterior grade")
			for h: float in [.34,.69,1.0]:
				var outside := Vector3(p.x+n.x*.82,level+h,p.y+n.y*.82)
				var inside := Vector3(p.x-n.x*.60,level+h,p.y-n.y*.60)
				var query := PhysicsRayQueryParameters3D.create(outside,inside,1,reject)
				var hit := world.intersect_ray(query)
				check(not hit.is_empty() and hit.rid in guards,"unprotected guard at %s/%s %.2f" % [edge,p,h])
				column_hits += int(not hit.is_empty())
			if i%int(ceil(2.1/.185))==5:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = player
				q.transform.origin = Vector3(p.x+n.x*.93,level+.62,p.y+n.y*.93)
				q.motion = Vector3(-n.x,0.,-n.y)*1.87
				q.collision_mask=1
				q.exclude=reject
				var m := world.cast_motion(q)
				check(m.size()==2 and m[0]>.15 and m[0]<.57,"guard failed actual capsule sweep "+str(p)+" "+str(m))
				sweeps += 1

	var ctrl := PhysicsRayQueryParameters3D.create(Vector3(-184.,1.45,164.9),Vector3(-184.,1.45,166.3),1,reject+guards)
	check(world.intersect_ray(ctrl).is_empty(),"negative control incorrect")
	print("R74_H03_PERIMETER ",JSON.stringify({"checks":checks,"failures":failures,"sweeps":sweeps,
		"probe_hits":column_hits,"added_panels":perimeter.panel_count,"detail_parts":perimeter.rendered_pieces}))
	quit(0 if failures.is_empty() else 1)
