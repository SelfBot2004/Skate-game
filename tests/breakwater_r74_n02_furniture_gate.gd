extends SceneTree
## Tests the two surveyed lights in the installed closed road, including
## current actual contact positions and an asset-removed route A/B control.
const N02 := "res://examples/breakwater_r74/BreakwaterR74N02QA.tscn"
const LIGHTS := ["L_N02_03","L_N02_04"]
var checks:=0
var failures: Array[String]=[]

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool,why: String) -> void:
	checks+=1
	if not ok and failures.size()<40:
		failures.append(why)

func _run() -> void:
	var selected := OS.get_cmdline_user_args()
	var scene := (load(N02 if selected.is_empty() else selected[0]) as PackedScene).instantiate() as Node3D
	root.add_child(scene)
	for i in 6: await physics_frame
	var lights:=scene.get_node_or_null("N02HeldFurniture")
	if lights==null or not lights.get("installed"):
		printerr("Expected approved N02 freight road lamp placements")
		quit(2)
		return
	var road:=scene.get_node("R74Terrain")
	var world:=scene.get_world_3d().direct_space_state
	var checked_ground := PackedVector3Array()
	var margins: Array[float] = []
	for spec: Dictionary in lights.assets:
		margins.append(float(spec.road_reserve_margin_m))
	check(lights.assets.size()==2 and lights.find_children("*","Light3D",true,false).is_empty(),"expected two passive road lamps")
	check(lights.get_node_or_null("L_N02_05")==null,"unverified Y08 lamp leaked")
	for i in LIGHTS.size():
		var pole := lights.get_node(LIGHTS[i]) as StaticBody3D
		var at := pole.global_position
		check(pole.get_child_count()==6,"pole material batches should remain bounded")
		check(margins[i]>.27,"pole entered usable road or footway")
		for height: float in [.29,1.,2.5,4.3,6.7]:
			for axis: Vector3 in [Vector3.RIGHT,Vector3.FORWARD]:
				var q := PhysicsRayQueryParameters3D.create(at+axis*.48+Vector3.UP*height,at-axis*.48+Vector3.UP*height,1)
				var hit := world.intersect_ray(q)
				check(hit.get("collider")==pole,"physical post missing")
		var floor := world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.2,at-Vector3.UP*.1,1,[pole.get_rid()]))
		check(not floor.is_empty() and absf(floor.position.y-at.y-.008)<.00006,"pole base off native terrain")
		# Existing road and footway supports are captured at metre-scale
		# intervals plus edge-controlled clearance near both lamp chainages.
	for i in 93:
		var s := lerpf(road.n02_start_s+.021,road.n02_end_s-.033,float(i)/92.)
		var c: Vector3=road.n02_center_at(s)
		var n: Vector2=road.n02_right_at(s)
		for off: float in [-5.46,-3.58,-2.4,0.,2.4,3.58]:
			checked_ground.append(c+Vector3(n.x,0,n.y)*off)
		var r: float=road.n02_pave_extent_at(s,1.)
		checked_ground.append(c+Vector3(n.x,0,n.y)*(r-.071))
	var a := _read(world,checked_ground)
	for i in a.size():
		check(not a[i].is_empty(),"witness unsupported")
		if not a[i].is_empty():
			check(not a[i][0].begins_with("N02HeldFurniture"),"shallow marker footprint intrudes route")
	scene.remove_child(lights)
	lights.queue_free()
	for i in 3: await physics_frame
	var b := _read(world,checked_ground)
	for i in a.size():
		check(a[i]==b[i],"existing road support changed")
	print("R74_N02_FURNITURE ",JSON.stringify({"checks":checks,"failures":failures,"native_route_rays":a.size(),
		"maintained_margin_m":margins.min(),"site":"2 source-anchor steel lighting columns, no traffic or yard change"}))
	quit(0 if failures.is_empty() else 1)

func _read(w: PhysicsDirectSpaceState3D,probes: PackedVector3Array) -> Array:
	var out := []
	for p in probes:
		var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.35,p-Vector3.UP*3.,1)
		var h := w.intersect_ray(q)
		out.append([String(h.collider.get_path()),h.position.y,h.normal] if not h.is_empty() else [])
	return out
