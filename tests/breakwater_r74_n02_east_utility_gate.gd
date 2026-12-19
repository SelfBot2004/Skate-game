extends SceneTree
const ROAD := preload("res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn")
const ART := preload("res://examples/breakwater_r74/streets/east_utility/N02EastUtilityArt.tscn")
var failed: Array[String] = []
var samples := 0
var low := 1.0
var high := -1.0

func _initialize() -> void:
	call_deferred("_run")

func _check(passed: bool, label: String) -> void:
	if not passed:
		failed.append(label)

func _contact(p: Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.2,p-Vector3.UP*.2))

func _run() -> void:
	var road := ROAD.instantiate()
	root.add_child(road)
	await physics_frame
	await physics_frame
	var t: Node = road.get_node("R74Terrain")
	var carriage := t.get_node_or_null("N02EastCarriageway") as MeshInstance3D
	if carriage == null:
		push_error("East road failed to build")
		quit(1)
		return
	var art := ART.instantiate()
	var baseline := carriage.mesh
	road.add_child(art)
	await physics_frame
	_check(art.pieces == 56,"56 modeled surface details")
	_check(carriage.mesh == baseline,"same carriageway geometry")
	_check(art.find_children("*","CollisionObject3D",true,false).is_empty(),"no collision owners added")
	_check(not carriage.material_override.get_shader_parameter("paint_verified_dashes"),"no road operation paint")
	for child: Node in art.find_children("*","MeshInstance3D",true,false):
		for local: Vector3 in child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p: Vector3 = child.to_global(local)
			var hit := _contact(p)
			samples += 1
			_check(not hit.is_empty() and hit.collider.get_parent() == carriage,"native road ray: "+str(p)+" "+str(hit.get("collider")))
			if not hit.is_empty():
				var delta: float = p.y - hit.position.y
				low = minf(low,delta)
				high = maxf(high,delta)
				_check(delta >= .0003 and delta <= .006,"cast art lies within visual cover tolerance: "+str(delta))
	print("East N02 utility castings: %d parts, %d native contacts; offsets %.3f..%.3f mm; %d failures" % [art.pieces,samples,low*1000,high*1000,failed.size()])
	for i in range(mini(failed.size(),12)):
		push_error(failed[i])
	quit(1 if failed.size() else 0)
