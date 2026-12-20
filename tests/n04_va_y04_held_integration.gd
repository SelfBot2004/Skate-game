extends SceneTree

const PREVIEW := preload("res://examples/breakwater_r74/n04_va_y04_integrated/N04VAY04HeldIntegratedQA.tscn")
var checks := 0
var failures: Array[String] = []
var max_floor_delta := 0.0
var max_interface_delta := 0.0
var world: PhysicsDirectSpaceState3D

func _initialize() -> void:
	run.call_deferred()

func ck(condition: bool, label: String) -> void:
	checks += 1
	if not condition and failures.size() < 30:
		failures.append(label)

func ray(p: Vector3, excludes: Array[RID]) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * .5, p - Vector3.UP * .6, 1, excludes))

func run() -> void:
	var preview := PREVIEW.instantiate() as Node3D
	root.add_child(preview)
	for frame: int in 6:
		await physics_frame
	ck(preview.approved and preview.holds.size() == 6, "isolated original and additional physical holds")
	if not failures.is_empty():
		print("N04_VA_Y04_HELD_INTEGRATION ", JSON.stringify({"checks":checks, "failures":failures}))
		quit(1)
		return
	world = preview.get_world_3d().direct_space_state
	var excludes: Array[RID] = []
	var stops := 0
	for cap: StaticBody3D in preview.holds:
		var normal := cap.global_basis.z
		var p := cap.global_position
		var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p + normal * .3, p - normal * .3, 1))
		var back := world.intersect_ray(PhysicsRayQueryParameters3D.create(p - normal * .3, p + normal * .3, 1))
		ck(hit.get("collider") == cap and back.get("collider") == cap, "solid cap from both directions: " + cap.name)
		if hit.get("collider") == cap and back.get("collider") == cap:
			stops += 2
		excludes.append(cap.get_rid())
	var original := PackedVector3Array()
	for face: Array in preview.source.asphalt_triangle_faces:
		for raw: Array in face:
			original.append(preview.v3(raw))
	var shape := preview.paved.get_child(0).shape as ConcavePolygonShape3D
	var faces := shape.get_faces()
	ck(faces.slice(0, original.size()) == original, "original 1212 road triangles retained byte-for-byte")
	ck(preview.find_children("*", "StaticBody3D", true, false).size() == 7, "one floor collision body and caps only")
	var floor_hits := 0
	for subset: PackedVector3Array in [preview.ramp_faces, preview.retained_faces]:
		for i: int in range(0, subset.size(), 3):
			var a := subset[i]
			var b := subset[i + 1]
			var c := subset[i + 2]
			for p: Vector3 in [(a + b + c) / 3., a * .61 + b * .21 + c * .18]:
				var hit := ray(p, excludes)
				ck(hit.get("collider") == preview.paved, "floor ownership at " + str(p))
				if hit.get("collider") == preview.paved:
					floor_hits += 1
					var dy := absf(hit.position.y - p.y)
					max_floor_delta = maxf(max_floor_delta, dy)
					ck(dy < .00015, "triangle plane support at " + str(p))
	var edges: Array = preview.walk.flush_edges
	var c0: Vector3 = preview.v3(edges[0][6])
	var c1: Vector3 = preview.v3(edges[1][6])
	var d := Vector3(c1.x - c0.x, 0., c1.z - c0.z).normalized()
	var crossings := 0
	for edge: Array in edges:
		for j: int in range(1, edge.size() - 1):
			var p: Vector3 = preview.v3(edge[j])
			var a := ray(p - d * .003, excludes)
			var b := ray(p + d * .003, excludes)
			ck(a.get("collider") == preview.paved and b.get("collider") == preview.paved, "single-owner flush crossing at " + str(p))
			if a.get("collider") == preview.paved and b.get("collider") == preview.paved:
				crossings += 1
				var seam := absf(a.position.y - b.position.y)
				max_interface_delta = maxf(max_interface_delta, seam)
				ck(seam < .00018, "flush native grade at " + str(p))
	print("N04_VA_Y04_HELD_INTEGRATION ", JSON.stringify({"checks":checks, "failures":failures,
		"path_center_length_m":preview.walk.path_center_length_m, "road_triangles_preserved":original.size()/3,
		"new_ramp_faces":preview.ramp_faces.size()/3, "retained_native_va_faces":preview.retained_faces.size()/3,
		"floor_probes":floor_hits, "same_floor_interface_probe_pairs":crossings,
		"stop_rays":stops, "max_floor_delta_mm":max_floor_delta*1000., "max_interface_delta_mm":max_interface_delta*1000.,
		"published_road_m":0.0, "published_path_m":0.0, "crossings_opened":0}))
	quit(int(not failures.is_empty()))
