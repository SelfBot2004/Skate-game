extends SceneTree

const YARD := preload("res://examples/breakwater_r74/va_y04/Y04ClosedServiceApproach.tscn")
const MODEL := preload("res://examples/breakwater_r74/y04_forecourt/Y04WorkshopFitout.tscn")
var failures: Array[String] = []
var checked := 0
var baseline: Array = []
var probes: Array[Vector3] = []

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, reason: String) -> void:
	checked += 1
	if not value:
		failures.append(reason)

func native_trace() -> Array:
	var space := root.world_3d.direct_space_state
	var output: Array = []
	for p in probes:
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*5.0,p-Vector3.UP*3.0,1))
		output.append([str(r.collider.name),r.position.y] if not r.is_empty() else [])
	for z: float in [212.25,213.2,214.2,215.2,216.2,217.2,217.75]:
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-85,1.50,z),Vector3(-92,1.50,z),1))
		output.append([str(r.collider.name), r.position.x] if not r.is_empty() else [])
	return output

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var packed: PackedScene = YARD if args.is_empty() else load(args[0]) as PackedScene
	if packed == null:
		printerr("Missing Y04 host scene")
		quit(2)
		return
	var yard := packed.instantiate()
	var placed := yard.get_node_or_null("Y04WorkshopFitout")
	root.add_child(yard)
	for i in 3: await physics_frame
	var dressing := yard.get_node("WorkshopDressing")
	if not args.is_empty():
		check(placed != null and placed.installed, "combined fitout installed at the intended host")
	if placed != null:
		yard.remove_child(placed)
		placed.free()
	check(dressing.installed, "surveying host was installed")
	for i in range(41):
		for j in range(39):
			probes.append(Vector3(-133.4+i*1.015,0.0,211.65+j*1.061))
	baseline = native_trace()
	check(baseline.all(func(sample): return not sample.is_empty()), "protected yard has native ground")
	for i in range(baseline.size()-7,baseline.size()):
		check(not baseline[i].is_empty() and baseline[i][0].begins_with("LockedGateLeaf"),"native locked leaf %s"%i)
	var model := MODEL.instantiate() as Node3D
	yard.add_child(model)
	for i in 3: await physics_frame
	check(model.installed, "art fitted")
	check(model.find_children("*","CollisionObject3D",true,false).is_empty(), "no new blockers")
	check(model.get_child_count() == 4, "one isolated group per station")
	var part_count := 0
	var min_padding := INF
	for station: Node3D in model.get_children():
		var body := dressing.get_node(station.get_meta("host_name")) as Node3D
		for mesh: MeshInstance3D in station.get_children():
			part_count += 1
			var aabb := mesh.transform * mesh.get_aabb()
			for vertex: int in 8:
				var point := body.to_local(station.to_global(aabb.get_endpoint(vertex)))
				var collider := body.get_child(0) as CollisionShape3D
				var dimensions := (collider.shape as BoxShape3D).size
				var delta := (point-collider.position).abs()
				var local := dimensions * .5 - delta
				min_padding = minf(min_padding,minf(local.x,minf(local.y,local.z)))
				check(local.x>.004 and local.y>.004 and local.z>.004, str(mesh.name)+" bound: "+str(point))
	var after := native_trace()
	for i in baseline.size():
		check(baseline[i] == after[i], "native ground or blocker changed: %d"%i)
	check(part_count == 66, "complete bespoke model count actual %s"%part_count)
	print(JSON.stringify({"checks":checked,"failures":failures.slice(0,8),"failure_count":failures.size(),"model_parts":part_count,"unchanged_native_contacts":baseline.size(),"minimum_bounding_margin_mm":min_padding*1000.0,"locked_gate":true}))
	quit(0 if failures.is_empty() else 1)
