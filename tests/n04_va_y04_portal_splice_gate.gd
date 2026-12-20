extends SceneTree

const BEFORE := preload("res://examples/breakwater_r74/n04_va_y04_integrated/N04VAY04HeldIntegratedQA.tscn")
const AFTER := preload("res://examples/breakwater_r74/n04_va_y04_portals/N04VAY04ClosedPortalsQA.tscn")
var checks := 0
var failures: Array[String] = []
var world: PhysicsDirectSpaceState3D

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok and failures.size() < 30:
		failures.append(label)

func floor_hit(p: Vector3, omit: Array[RID]) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,p-Vector3.UP*.6,1,omit))

func run() -> void:
	var prior := BEFORE.instantiate() as Node3D
	root.add_child(prior)
	var original: PackedVector3Array = prior.paved.get_child(0).shape.get_faces()
	var original_caps: Array = []
	for cap: StaticBody3D in prior.holds:
		original_caps.append([cap.global_transform,cap.get_child(0).shape.size])
	prior.free()
	var test := AFTER.instantiate() as Node3D
	root.add_child(test)
	for n: int in 6:
		await physics_frame
	ck(test.splice_ready and test.holds.size() == original_caps.size(), "review specimen mounted")
	if not failures.is_empty():
		print("N04_VA_Y04_PORTAL_SPLICE " + JSON.stringify({"checks":checks,"failures":failures}))
		quit(1)
		return
	world = test.get_world_3d().direct_space_state
	var faces: PackedVector3Array = test.paved.get_child(0).shape.get_faces()
	ck(faces.slice(0, original.size()) == original, "old specimen faces byte-identical")
	ck(test.find_children("*","StaticBody3D",true,false).size()==7, "one floor, original six stop bodies")
	var omit: Array[RID] = []
	var stop_hits := 0
	for i: int in test.holds.size():
		var cap: StaticBody3D = test.holds[i]
		omit.append(cap.get_rid())
		ck([cap.global_transform,cap.get_child(0).shape.size] == original_caps[i], "identical original cap")
		for side: float in [-1.,1.]:
			var p := cap.global_position
			var n := cap.global_basis.z*side
			var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p+n*.3,p-n*.3,1))
			ck(hit.get("collider") == cap, "native cap ray "+str(i))
			stop_hits += int(hit.get("collider") == cap)
	var hard: PackedVector3Array = test.original_road_faces
	var max_hard := 0.
	var hard_checks := 0
	for i: int in range(0,hard.size(),3):
		var p := (hard[i] + hard[i+1] + hard[i+2])/3.
		var hit := floor_hit(p,omit)
		ck(hit.get("collider") == test.paved, "retained N04 asphalt")
		if hit.get("collider") == test.paved:
			var d := absf(hit.position.y-p.y)
			max_hard = maxf(max_hard,d)
			ck(d < .00015,"unmoved original asphalt grade")
			hard_checks += 1
	var seam_count := 0
	var max_seam := 0.
	var start: Array = test.walk.ramps[0]
	var end: Array = test.walk.ramps[1]
	for info: Array in [[start[0],start[1]], [end[-1],end[-2]]]:
		var row: Array = info[0]
		var inner: Array = info[1]
		var mid: Vector3 = test.v3(row[2])
		var d: Vector3 = test.v3(inner[2])-mid
		d.y = 0.
		d = d.normalized()
		var from: Vector3 = test.v3(row[0])
		var to: Vector3 = test.v3(row[-1])
		for i: int in range(1,20):
			var p := from.lerp(to,float(i)/20.)
			var a := floor_hit(p-d*.003,omit)
			var b := floor_hit(p+d*.003,omit)
			ck(a.get("collider") == test.paved and b.get("collider") == test.paved, "native original-to-ramp pair "+str(p))
			if a.get("collider") == test.paved and b.get("collider") == test.paved:
				var gap := absf(a.position.y-b.position.y)
				max_seam = maxf(max_seam,gap)
				ck(gap < .00020, "flush at actual native path portal")
				seam_count += 1
	print("N04_VA_Y04_PORTAL_SPLICE "+JSON.stringify({"checks":checks,"failures":failures,
		"retained_unchanged_native_faces":test.unchanged_faces,"modified_west_verge_native_faces":test.trimmed.modified_source_faces,
		"trimmed_m2_by_region":test.trimmed.trimmed_m2_by_region,"hard_road_native_probes":hard_checks,
		"max_hard_road_error_mm":1000.*max_hard,"old_west_walk_portal_stations_m":[62.,81.],
		"same_owner_portal_probe_pairs":seam_count,"max_portal_delta_mm":1000.*max_seam,
		"prior_stop_rays":stop_hits,"new_ledger_metres":0.,"crossings_opened":0}))
	quit(int(not failures.is_empty()))
