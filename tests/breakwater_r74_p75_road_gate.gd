extends SceneTree

var tested := 0
var failed := 0
var max_error := 0.0

func _initialize() -> void:
	call_deferred("_run")

func _hit(world: World3D, p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.35,p-Vector3.UP*.35,1)
	return world.direct_space_state.intersect_ray(q)

func _check(test: bool, label: String) -> void:
	tested += 1
	if not test:
		failed += 1
		if failed < 15: print("FAIL ",label)

func _run() -> void:
	var old := (load("res://examples/breakwater_r74/BreakwaterR74WeighbridgeDetailQA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(old)
	for i in range(5): await physics_frame
	var previous: Node3D = old.get_node("R74Terrain")
	var probes: Array[Vector3] = []
	var grades: Array[float] = []
	for i in range(33):
		var s := 241.70 + i*.5
		for u in [-6.0,-3.6,-.4,.4,3.6,6.0]:
			var c: Vector3 = previous.n02_center_at(s)
			var right: Vector2 = previous.n02_right_at(s)
			c += Vector3(right.x,0.,right.y)*u
			var hit := _hit(old.get_world_3d(),c)
			if not hit.is_empty():
				probes.append(c)
				grades.append(hit.position.y)
	_check(probes.size()==198,"full 16m hold native controls")
	old.queue_free()
	for i in range(4): await physics_frame
	var candidate := (load("res://examples/breakwater_r74/BreakwaterR74P75RoadQA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(candidate)
	for i in range(6): await physics_frame
	var terrain: Node3D = candidate.get_node("R74Terrain")
	_check(terrain.p75_road_installed and terrain.n02_installed and terrain.weighbridge_installed,"two new roads and both previous stages coexist")
	for i in range(probes.size()):
		var hit := _hit(candidate.get_world_3d(),probes[i])
		_check(not hit.is_empty() and absf(hit.position.y-grades[i])<.0001,"unchanged held floor")
	for i in range(2):
		var span: Vector2 = terrain.p75_road_spans[i]
		var prefix := "P75RoadWest" if i==0 else "P75RoadEast"
		for j in range(ceili((span.y-span.x)/.225)):
			var s := span.x+.071+j*.225
			if s>span.y: continue
			for u in [-6.10,-5.5,-4.3,-3.78,-3.5,-2.7,-1.3,-.24,0.,.24,1.3,2.7,3.5,3.78,4.3,5.5,6.10]:
				var center: Vector3 = terrain.p75_road_center_at(s)
				var right: Vector2 = terrain.p75_road_right_at(s)
				var expected: float = terrain.p75_road_surface_y(s,u)
				var point := Vector3(center.x+u*right.x,expected,center.z+u*right.y)
				var hit := _hit(candidate.get_world_3d(),point)
				var exact := not hit.is_empty() and String(hit.collider.get_parent().name).begins_with(prefix)
				_check(exact,"new native road body %s s=%s u=%s" % [prefix,s,u])
				if exact:
					var error:=absf(hit.position.y-expected)
					max_error = maxf(max_error,error)
					_check(error < .004, "crossfall match")
	print("P75 closed N02 road: %d/%d max sampler vs actual %.3fmm" % [tested-failed,tested,max_error*1000.])
	quit(int(failed>0))
