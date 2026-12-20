extends SceneTree
const ARCH := preload("res://examples/breakwater_r74/architecture/Architecture.tscn")
const SERVICES := preload("res://examples/breakwater_r74/pump_east_services/PumpEastServices.tscn")
var errors: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	checks += 1
	if not ok:
		errors.append(label)

func ray(a:Vector3,b:Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func access_sample() -> Array:
	var keys: Array = []
	for x:float in [-8.,-7.5,-7.,-6.5,-6.]:
		for y:float in [.4,1.2,1.8,2.4,2.62]:
			keys.append(ray(Vector3(x,y,309.8),Vector3(x,y,308.1)))
	return keys

func run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var arch := ARCH.instantiate()
	arch.name = "R71Architecture"
	host.add_child(arch)
	for n in 3: await physics_frame
	var wall := arch.get_node("B11/east/Wall")
	var entrance := arch.get_node("B11/south/ClosedPreviewDoor")
	var bodies := host.find_children("*","CollisionObject3D",true,false)
	var before := access_sample()
	check(before[12].get("collider") == entrance, "actual south staff door remains closed")
	var lane := SERVICES.instantiate()
	host.add_child(lane)
	for n in 3: await physics_frame
	check(lane.installed and lane.get_child_count()==3, "three installed east wall fittings")
	check(access_sample()==before, "same south entrance rays after installation")
	check(host.find_children("*","CollisionObject3D",true,false)==bodies, "native architecture collision list identical")
	check(lane.find_children("*","Light3D",true,false).is_empty(), "no active lighting")
	var mm: Array[Dictionary] = []
	var sockets := 0
	var visual_count := 0
	for station: Node3D in lane.get_children():
		var first := true
		var bounds := AABB()
		for mesh:MeshInstance3D in station.find_children("*","MeshInstance3D",true,false):
			var b := mesh.global_transform * mesh.get_aabb()
			bounds = b if first else bounds.merge(b)
			first = false
			visual_count += 1
			if mesh.mesh.resource_path.begins_with("res://art/bd04/plant_b26/pump-service-pole-parts.glb"):
				sockets += 1
		check(not first, "real meshes "+str(station.name))
		check(bounds.position.x >= 7.991 and bounds.position.x < 8.005, "back of fitting sits on east plane")
		check(bounds.end.x <= 8.31, "fitting projection under 310 mm")
		check(bounds.position.y >= 2.4 and bounds.end.y < 4., "keeps raised envelope below eaves")
		check(bounds.position.z > 298.9 and bounds.end.z < 305., "only middle east wall")
		for z:float in [bounds.position.z+.02,bounds.get_center().z,bounds.end.z-.02]:
			var y := bounds.get_center().y
			var hit := ray(Vector3(8.38,y,z),Vector3(7.85,y,z))
			check(hit.get("collider")==wall and absf(hit.get("position",Vector3.ZERO).x-8.)<.006, "original B11 east wall under fitting")
		mm.append({"id":station.name,"xz":[bounds.position.x,bounds.position.z,bounds.end.x,bounds.end.z],
			"bottom_y":bounds.position.y,"upper_y":bounds.end.y})
	check(sockets==2, "two actual imported Pack06 socket meshes")
	print("PUMP_EAST_SERVICES_GATE "+JSON.stringify({"checks":checks,"errors":errors,"bounds":mm,"parts":visual_count,"imported_socket_instances":sockets,"unchanged_access_rays":before.size(),"scope":"native_original_architecture_only"}))
	quit(int(not errors.is_empty()))
