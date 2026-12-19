extends SceneTree

const Scene := preload("res://art/bd04/freight/despatch/LU02DispatchClosedPreview.tscn")
var failures := PackedStringArray()
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)

func mesh_bounds(owner: Node3D) -> AABB:
	var bounds := AABB()
	var initialized := false
	for child: Node in owner.find_children("*","MeshInstance3D",true,false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		var b := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(b) if initialized else b
		initialized = true
	return bounds

func run() -> void:
	var scene := Scene.instantiate() as Node3D
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var group := scene.get_node("DispatchDressing")
	var space := scene.get_world_3d().direct_space_state
	var typed_bounds: Array[AABB] = []
	var stack_heights := PackedFloat32Array()
	var floor_tops := PackedFloat32Array()
	for i in range(1,4):
		var stack := group.get_node("ReturnStack%d"%i) as Node3D
		var actual := mesh_bounds(stack)
		typed_bounds.append(actual)
		stack_heights.append(actual.size.y)
		check(actual.position.y > -0.001 and actual.position.y < 0.005, "grounded stack %d"%i)
		check(actual.position.x > -6.65 and actual.end.x < -1.50 and actual.position.z > 2 and actual.end.z < 4.65, "reserved southwest area %d"%i)
		var ray := PhysicsRayQueryParameters3D.create(stack.position+Vector3.UP*1.3,stack.position-Vector3.UP*.1)
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty() and hit.collider == stack and absf(hit.position.y-actual.end.y)<0.004,"stack collider agrees %d"%i)
	for i in range(typed_bounds.size()-1):
		check(typed_bounds[i+1].position.x-typed_bounds[i].end.x > 0.2, "stack separation %d"%i)
	var drain := group.get_node("FlushStaffThresholdChannel") as Node3D
	var db := mesh_bounds(drain)
	check(db.end.y>0.0003 and db.end.y<0.0035 and db.position.y < -0.2, "drain upper face flush")
	check(db.size.z>1.99 and db.size.z<2.01 and db.end.x<6.3, "drain clear of gate")
	for i in range(29):
		for j in range(9):
			var p := Vector3(4.95+i*0.05,0.32,1.6+j*0.15)
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*0.7))
			check(not h.is_empty() and h.collider.name=="PreviewFloor" and absf(h.position.y)<0.0005, "flat staff approach %d,%d"%[i,j])
			if not h.is_empty():
				floor_tops.append(h.position.y)
	for z: float in [1.57,1.88,2.2,2.52,2.83]:
		var p := Vector3(6.72,1.1,z)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.RIGHT))
		check(not h.is_empty() and h.collider.name=="StaffGateLocked", "gate retained at %.2f"%z)
	for k in range(360):
		var az := TAU*k/360.0
		var origin := Vector3(0,2.55,0)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+Vector3(cos(az),0,sin(az))*20))
		check(not h.is_empty(), "closed perimeter ray %d"%k)
	print(JSON.stringify({"checks":checks,"failures":failures,"stack_heights_m":stack_heights,"drain_top_m":db.end.y,"staff_floor_probes":floor_tops.size(),"gate":"locked","outside_connection":false}))
	quit(0 if failures.is_empty() else 1)
