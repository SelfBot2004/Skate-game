extends SceneTree
## The new authored conduit is mounted next to actual project Pack06 flood lights.
const BASE := preload("res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn")
const LANE := preload("res://examples/breakwater_r74/quay_utility_detail/QuayUtilityDetail.tscn")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func run() -> void:
	var map := BASE.instantiate() as Node3D
	root.add_child(map)
	for i in 8:
		await physics_frame
	var space := map.get_world_3d().direct_space_state
	var originals := map.find_children("*","CollisionObject3D",true,false)
	var markers: Array[Vector3] = []
	var baseline: Array[Dictionary] = []
	for x: float in [-20., -16., -12., -7., 1., 5., 23.4, 37.5, 48.7, 51.2]:
		for z: float in [291., 292.2, 293.2, 294.2, 309.3, 311.]:
			markers.append(Vector3(x,2.,z))
	for marker in markers:
		baseline.append(ray(space,marker,marker-Vector3.UP*4.))
	var addition := LANE.instantiate() as Node3D
	map.add_child(addition)
	for i in 8:
		await physics_frame
	var triangles := 0
	var min_height := INF
	var reach := 0.0
	for instance: Node3D in addition.get_children():
		var host := map.get_node_or_null("R71Architecture/%s/north" % instance.get_meta("register_anchor")) as Node3D
		ck(host != null, "native host facade: %s" % instance.name)
		ck(map.get_node_or_null("Pass3Marine/%s" % instance.get_meta("associated_fixture")) != null, "paired existing flood: %s" % instance.name)
		if host == null:
			continue
		for part: MeshInstance3D in instance.find_children("*","MeshInstance3D",true,false):
			var b: AABB = part.global_transform * part.get_aabb()
			min_height = minf(min_height,b.position.y)
			reach = maxf(reach,host.global_position.z-b.position.z)
			var from := b.get_center() - Vector3(0,0,0.175)
			var to := from
			to.z = host.global_position.z + .12
			var hit := ray(space,from,to)
			ck(not hit.is_empty() and host.is_ancestor_of(hit.collider), "actual mounting wall at %s/%s"%[instance.name,part.name])
			ck(b.position.y > 2.28 and b.end.z <= host.global_position.z + .0001, "above approach and outside facade")
			triangles += part.mesh.get_faces().size()/3
	for i in markers.size():
		var p := markers[i]
		ck(ray(space,p,p-Vector3.UP*4.) == baseline[i],"same walkway contact")
	ck(addition.get_child_count()==4,"four placed assemblies")
	ck(addition.find_children("*","CollisionObject3D",true,false).is_empty(),"no new collisions")
	ck(addition.find_children("*","Light3D",true,false).is_empty(),"no new active lights")
	ck(map.find_children("*","CollisionObject3D",true,false)==originals,"same bodies and closures")
	print("QUAY_UTILITY_DETAIL_GATE ",JSON.stringify({"checks":checks,"errors":failures,"assemblies":addition.get_child_count(),"unchanged_walk_rays":markers.size(),"triangles":triangles,"minimum_height_m":min_height,"maximum_protrusion_m":reach}))
	quit(int(not failures.is_empty()))
