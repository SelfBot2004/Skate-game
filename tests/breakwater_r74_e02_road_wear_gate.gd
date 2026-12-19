extends SceneTree
const ROAD := preload("res://examples/breakwater_r74/BreakwaterR74E02QA.tscn")
const ART := preload("res://examples/breakwater_r74/streets/e02_surface/E02RoadWear.tscn")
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
	var carriage := t.get_node_or_null("E02NorthCarriageway") as MeshInstance3D
	if carriage == null:
		push_error("E02 road failed to build")
		quit(1)
		return
	var art := ART.instantiate()
	var south := t.get_node("E02SouthCarriageway") as MeshInstance3D
	var baseline := carriage.mesh
	var south_base := south.mesh
	road.add_child(art)
	await physics_frame
	_check(art.get_child_count() == 4,"four modeled surface strata")
	_check(carriage.mesh == baseline and south.mesh == south_base,"same north and south carriageway geometry")
	_check(south.material_override == carriage.material_override,"two exact E02 surface bindings")
	for surface in [south,carriage]:
		var uvs: PackedVector2Array = surface.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		_check(not uvs.is_empty() and uvs[0].x>=52. and uvs[0].x<=145.,"metre chainage UV2")
	_check(art.find_children("*","CollisionObject3D",true,false).is_empty(),"no collision owners added")
	_check(carriage.material_override.shader.resource_path.ends_with("e02_asphalt.gdshader"),"E02 road finish attached")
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
	print("E02 surfacing and sealed stopcock: %d parts, %d native contacts; offsets %.3f..%.3f mm; %d failures" % [art.get_child_count(),samples,low*1000,high*1000,failed.size()])
	for i in range(mini(failed.size(),12)):
		push_error(failed[i])
	quit(1 if failed.size() else 0)
