extends SceneTree

const ROOT := "res://examples/breakwater_r74/"
const BOX := Rect2(-465,-14,14,10)
var failures: Array = []
var checks := 0
var max_grade_delta := 0.0
var floor_samples := 0
var min_y := INF
var max_y := -INF
var seam_max := 0.0
var barrier_rays := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, why: Variant) -> void:
	checks += 1
	if not ok: failures.append(why)

func make(path:String)->Node3D:
	var p := load(ROOT+path) as PackedScene
	if p == null: return null
	var w := p.instantiate() as Node3D
	root.add_child(w)
	return w

func wait3() -> void:
	for i in 3: await physics_frame

func floor_at(p:Vector2,ignore:Array[RID]=[])->Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x,1.35,p.y),Vector3(p.x,-2,p.y),1,ignore)
	return root.world_3d.direct_space_state.intersect_ray(q)

func yname(h:Dictionary)->String:
	return String(h.collider.name) if not h.is_empty() else ""

func edges(i:int, x:float,z:float, u:float)->PackedVector2Array:
	var a := Vector2(x+u,z) if i<2 else Vector2(x,z+u)
	var b := Vector2(x-u,z) if i<2 else Vector2(x,z-u)
	return PackedVector2Array([a,b])

func coordinates()->PackedVector2Array:
	var p := PackedVector2Array()
	for i in 46:
		for j in 35:
			p.append(Vector2(lerpf(-464.987,-451.013,float(i)/45.),lerpf(-13.989,-4.011,float(j)/34.)))
	for i in 27:
		for t in [-14.25,-14.03,-3.97,-3.75]:
			p.append(Vector2(lerpf(-466.,-450.,float(i)/26.),t))
	for i in 19:
		for x in [-465.23,-465.03,-450.97,-450.75]:
			p.append(Vector2(x,lerpf(-14.75,-3.77,float(i)/18.)))
	return p

func verify_inventory(unit:Node3D)->void:
	var panel := unit.get_node("FreightYardDressing")
	for label in ["LashingBarRack","TwistlockBin","ReeferPlugGantry"]:
		var object := panel.get_node_or_null(label)
		ck(object != null and not object.find_children("*","MeshInstance3D",true,false).is_empty(),["source visual",label])
	var returns := unit.get_node("DispatchDressing")
	var total := 0
	for n in 3:
		var group := returns.get_node_or_null("ReturnStack%d"%(n+1)) as StaticBody3D
		ck(group != null and group.collision_layer==1,["solid returns rack",n])
		if group == null: continue
		var items := 0
		for child in group.get_children():
			if child is Node3D and not child is CollisionShape3D: items += 1
		ck(items==4-n,["exact stack items",n,items])
		total += items
		var q := group.global_position
		q.y += 1.0
		var h := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q,q-Vector3.UP*1.2))
		ck(not h.is_empty() and h.collider == group,["returns collide on normal layer",n,yname(h)])
	ck(total==9,"nine original return pallets")
	var drain := returns.get_node_or_null("FlushStaffThresholdChannel") as Node3D
	ck(drain != null and drain.find_children("*","StaticBody3D",true,false).is_empty(),"source drain stays noncolliding")
	var original_paths := ["NorthFence","SouthFence","WestFence","EastNorthFence","EastSouthFence","StaffGateLocked"]
	for path in original_paths:
		ck(unit.get_node_or_null(path) is StaticBody3D,["original closed perimeter",path])

func verify_closure(unit:Node3D, p_y:float)->void:
	var state := root.world_3d.direct_space_state
	# Return stacks were tested on the normal layer. Ignore just their known RIDs
	# for perimeter-only rays so staged interior cargo cannot hide a fence gap.
	var omit: Array[RID] = []
	for stack in unit.get_node("DispatchDressing").find_children("ReturnStack*","StaticBody3D",true,false):
		omit.append(stack.get_rid())
	for i in 360:
		var t := TAU*float(i)/360.0
		var direction := Vector3(cos(t),0,sin(t))
		for u in [.028,1.25,2.55]:
			var from := Vector3(-458,p_y+u,-9)
			var hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+direction*20.,1,omit))
			barrier_rays += 1
			ck(not hit.is_empty() and hit.collider.get_parent()==unit,["physical perimeter from center",i,u,yname(hit)])
	for x in [-450.3,-451.8]:
		for z in [-7.36,-7.08,-6.8,-6.52,-6.24]:
			var q := Vector3(x,p_y+.85,z)
			var hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(q,Vector3(-902.12-x,q.y,z)))
			barrier_rays += 1
			ck(yname(hit) == "StaffGateLocked",["gate shut both directions",x,z,yname(hit)])
	var cap := CapsuleShape3D.new()
	cap.radius=.32
	cap.height=1.8
	var cast := PhysicsShapeQueryParameters3D.new()
	cast.shape=cap
	cast.transform=Transform3D(Basis.IDENTITY,Vector3(-450.0,p_y+1.,-6.8))
	cast.motion=Vector3(-2.3,0,0)
	var hit := state.cast_motion(cast)
	ck(hit[0] > .15 and hit[0] < .65,["normal layer gate stops capsule",hit])
	var leaf := unit.get_node("StaffGateLocked") as StaticBody3D
	leaf.collision_layer=0
	await wait3()
	var negative := state.cast_motion(cast)
	ck(negative[0] > .999,["same intent passes only test-disabled gate",negative])
	leaf.collision_layer=1
	await wait3()

func _run()->void:
	var control := make("BreakwaterR74BendQA.tscn")
	if control == null: quit(2); return
	await wait3()
	var survey := coordinates()
	var original: Array[float] = []
	for p in survey:
		var h := floor_at(p)
		original.append(h.position.y if not h.is_empty() else INF)
	root.remove_child(control)
	control.free()
	await wait3()
	var args := OS.get_cmdline_user_args()
	var selected := args[0].trim_prefix(ROOT) if not args.is_empty() else "BreakwaterR74LU02QA.tscn"
	var scene := make(selected)
	if scene == null: quit(2); return
	await wait3()
	var terrain := scene.get_node("R74Terrain")
	var pad := terrain.get_node_or_null("LU02FreightPadSurface") as StaticBody3D
	var unit := scene.get_node_or_null("LU02DispatchDressing") as Node3D
	ck(pad != null and unit != null and unit.installed and terrain.lu02_installed,"native grade and dressing installed")
	if not failures.is_empty():
		print(JSON.stringify(failures))
		quit(1); return
	var macros := 0
	for body in scene.find_children("*","StaticBody3D",true,false):
		if String(body.name) == "MacroFormationCollision": macros += 1
	ck(macros == 1 and unit.get_node_or_null("PreviewFloor") == null,["one macro owner, no stacked draft slab",macros])
	ck(String(ProjectSettings.get_setting("application/run/main_scene")) == "res://main.tscn","game default remains main")
	verify_inventory(unit)
	await verify_closure(unit,1.045)
	# Isolate all decoration and fence bodies for floor-only exclusivity tests.
	for body in unit.find_children("*","StaticBody3D",true,false):
		body.collision_layer=4
	await wait3()
	for i in survey.size():
		var p := survey[i]
		var h := floor_at(p)
		var want := "LU02FreightPadSurface" if BOX.has_point(p) else "MacroFormationCollision"
		var delta := absf(h.position.y-original[i]) if not h.is_empty() else INF
		max_grade_delta = maxf(max_grade_delta,delta)
		if BOX.has_point(p) and not h.is_empty():
			min_y=minf(min_y,h.position.y)
			max_y=maxf(max_y,h.position.y)
		var double := false
		if not h.is_empty():
			var second := floor_at(p,[h.rid])
			double=not second.is_empty() and absf(second.position.y-h.position.y)<.002
		ck(not h.is_empty() and yname(h)==want and delta < .0001 and not double,
			["unique preserved native grade",p,want,yname(h),delta,double])
		floor_samples += 1
	for edge in 4:
		for i in 29:
			var f := lerpf(.013,.987,float(i)/28.)
			var q := Vector2(-465. if edge==0 else -451.,lerpf(-14.,-4.,f)) if edge<2 else Vector2(lerpf(-465.,-451.,f),-14. if edge==2 else -4.)
			var pts := edges(edge,q.x,q.y,.003)
			var a := floor_at(pts[0])
			var b := floor_at(pts[1])
			var valid := not a.is_empty() and not b.is_empty() and yname(a)!=yname(b)
			var delta := absf(a.position.y-b.position.y) if valid else INF
			seam_max=maxf(seam_max,delta)
			ck(valid and delta<.001,["exclusive exact seam pair",edge,i,yname(a),yname(b),delta])
	print("R74_LU02_NATIVE ",JSON.stringify({"checks":checks,"failure_count":failures.size(),"first_failures":failures.slice(0,16),
		"floor_columns":floor_samples,"barrier_rays":barrier_rays,"native_tops_m":[min_y,max_y],"delta_m":max_grade_delta,
		"max_sampled_seam_pair_m":seam_max,"one_macro_owner":macros==1,"gate_held":true,"outside_route":false,"scene":selected}))
	quit(0 if failures.is_empty() else 1)
